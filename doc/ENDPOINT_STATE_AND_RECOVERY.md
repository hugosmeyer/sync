# Endpoint state, retry/backoff, timeouts, and catastrophic-failure review

This document captures the multi-endpoint sync design: state model, recovery flows, retry/backoff regime, timeouts, purge rules, and a review of catastrophic-failure scenarios.

---

## 1. Endpoint state (recap)

Per endpoint, stored locally:

| State | Meaning |
|-------|--------|
| **Connection state** (+ timestamp) | Observable: can we reach the endpoint? |
| **Service state** (+ timestamp) | In service (send updates) / Out of service (don’t send; doesn’t block purge) |
| **Admin state** (+ timestamp) | Normal / Paused (don’t send; blocks purge for this endpoint) |
| **Last successful sequence** | Last sequence successfully applied to this endpoint |

**Purge rule:** A sequence is purged from the delta only when **every in-service endpoint** has that sequence as successful. **Paused** endpoints block purge (their “unprocessed” rows are retained). **Out of service** endpoints do not block purge.

**Trip switch (paused → out of service):** When an endpoint is **paused**, a configurable **unprocessed-row count threshold** is used: if the number of unprocessed rows that would need to go to that endpoint exceeds the threshold, the endpoint is automatically moved to **out of service**. Sequences that no longer need to go to any paused endpoint can be purged. The same threshold **N** is used when all endpoints are out of service: keep the last **N** sequences and purge older ones (see §5 and §7.1).

**Coming back from out of service:** Operator sets endpoint to **in service** only after full refresh. The intended flow: (1) Set endpoint to **in service**; (2) Immediately record **current max sequence** as **last successful sequence** for that endpoint (so purge can discard older rows); (3) Endpoint is **paused** to allow full refresh to complete; (4) After full refresh, set **admin state** to normal (unpause). Pause does not change last_successful_sequence; it just stops sending until unpause. Full refresh aligns data; last_successful_sequence was set at “in service” time so the endpoint is considered “caught up” for purge purposes.

---

## 2. Timeouts (class and instance)

- **Class-level timeout:** Each endpoint **class** (e.g. MS SQL, Kafka) has a default **timeout in milliseconds** (connect + request, or per-operation as appropriate).
- **Instance-level override:** Each endpoint **instance** can override that timeout in its own config (same key, e.g. `timeout_ms`).
- All timeouts are in **milliseconds** for precision and consistency.

Example config shape:

```ini
[EndpointClass.Mssql]
timeout_ms = 30000

[EndpointClass.Kafka]
timeout_ms = 5000

[Endpoint.prod-mssql]
class = Mssql
# optional override:
timeout_ms = 60000
```

---

## 3. Retry / backoff regime

When an endpoint is **unpaused and in service** but a send fails (unreachable, error response, timeout, etc.):

1. **Retry with backoff** for that endpoint (do not mark the row as successful for that endpoint; do not advance last_successful_sequence).
2. After backoff reaches a **threshold** (e.g. elapsed time or number of consecutive failures), transition the endpoint to **paused** (not out of service). From paused, the trip switch (unprocessed count) may later move it to **out of service**.
3. Other endpoints continue to receive updates; purge is still gated by in-service endpoints (and paused endpoints block purge).

**Proposed regime (concrete):**

| Parameter | Meaning | Suggested default |
|-----------|--------|-------------------|
| **Initial backoff** | Delay after first failure before next attempt | 1_000 ms |
| **Max backoff** | Cap on delay between attempts | 60_000 ms |
| **Backoff multiplier** | Multiply delay after each failure (e.g. exponential) | 2.0 |
| **Backoff threshold → paused** | After this, move endpoint to **paused** | e.g. 5 minutes total in backoff, or 10 consecutive failures (configurable) |

**Behaviour:**

- On first failure for an endpoint: wait **initial_backoff** ms, then retry the same row (or next attempt).
- On each subsequent failure: wait `min(previous_delay * multiplier, max_backoff)`, then retry.
- **Success** resets the failure count / backoff state for that endpoint (next failure starts again at initial_backoff).
- When **threshold** is reached (e.g. 5 minutes of cumulative backoff, or 10 consecutive failures, whichever is configured):
  - Set endpoint **admin state** to **paused** (and record timestamp).
  - Optionally set **connection state** to down.
  - Stop sending to that endpoint until an operator unpauses (or trip switch moves it to out of service).
- The **row** that was being sent when we gave up is **not** marked as successful for this endpoint; it remains “to be sent” when the endpoint is unpaused (or replayed after coming back in service). So we do **not** advance last_successful_sequence on failure.

**Config shape (suggested):**

- **Class-level** (optional instance override):
  - `backoff_initial_ms`
  - `backoff_max_ms`
  - `backoff_multiplier`
  - `backoff_threshold_consecutive_failures` and/or `backoff_threshold_elapsed_ms` (after which → paused)

---

## 4. Alerting (system-driven pause and out of service)

When the **system** automatically (i) moves an endpoint to **paused** (e.g. after backoff threshold), or (ii) moves an endpoint to **out of service** (trip switch), an alert is sent.

**Config:**

- **MSISDNs:** A list of phone numbers (or other identifiers) to notify. Example: `+27123456789`, `+27987654321`.
- **Command:** A command template executed to send the alert. Placeholders:
  - `{msisdn}` — replaced with each configured MSISDN in turn.
  - `{message}` — replaced with a short message from the system (e.g. endpoint name, new state, timestamp).

The system runs the command **once per MSISDN**, each time substituting that MSISDN and the same message. Example: if the command is `send-sms --to {msisdn} --body "{message}"`, and MSISDNs are `+27111111111`, `+27222222222`, the system runs:

- `send-sms --to +27111111111 --body "Endpoint prod-mssql moved to paused (backoff threshold) at 2025-03-13 14:00:00"`
- `send-sms --to +27222222222 --body "Endpoint prod-mssql moved to paused (backoff threshold) at 2025-03-13 14:00:00"`

**When to alert:** Only for **system-driven** state changes: (1) transition to **paused** due to backoff threshold, (2) transition to **out of service** due to trip switch. Operator-driven changes (manual pause, manual out of service, manual in service) do not trigger this alert (optional: could add a separate “operator action” notification if desired).

**Example config shape:**

```ini
[Alerts]
# Comma-separated or one per line
msisdns = +27123456789, +27987654321
# Command: {msisdn} and {message} are replaced
command = /opt/sync/bin/send-alert --to {msisdn} --text "{message}"
```

---

## 5. Purge when all endpoints are out of service

When **all** endpoints (for the relevant table or globally) are **out of service**, we still purge to avoid unbounded delta growth:

- **Keep** the last **N** sequences (do not purge them).
- **Purge** sequences older than that (i.e. sequence &lt; (current_max − N + 1) or equivalent).

**N** is the **same** configurable value as the **trip-switch threshold** (the unprocessed-row count above which a paused endpoint is moved to out of service). So one config knob controls both: how many rows can pile up before we flip paused → out of service, and how many sequences we retain when everyone is out of service.

---

## 6. Summary of flows

| Event | Effect |
|-------|--------|
| Send success | Update last_successful_sequence for that endpoint; reset backoff state. |
| Send failure | Backoff; retry; after threshold → **paused**. |
| Operator pauses | Admin state = paused; blocks purge; no change to last_successful_sequence. |
| Unprocessed count > trip threshold (while paused) | Endpoint → **out of service**; no longer blocks purge. |
| Operator sets out of service → in service | Set last_successful_sequence = current max; set admin = paused; run full refresh; then admin = normal. |
| Purge | Only when every **in-service** endpoint has the sequence as successful; **paused** endpoints block purge. |

---

## 7. Catastrophic-failure review

Below are scenarios that could cause catastrophic failure (data loss, permanent inconsistency, unbounded growth, or total stall) and how the design addresses them.

**5.1 Source (Informix) delta table growth without bound**

- **Risk:** Endpoints stay paused or out of service; we never purge; delta tables grow until the source runs out of space or performance collapses.
- **Mitigation:** (1) Trip switch: paused endpoints with too many unprocessed rows go **out of service**, so their rows can be purged once in-service endpoints have applied. (2) Purge only waits for **in-service** endpoints. So as long as at least one endpoint is in service and making progress, purge can run and source deltas don’t grow forever. (3) If **all** endpoints are out of service, you have no one to send to; purge could still run (no one is “in service” to wait for). Define explicitly: if no endpoint is in service for a table, purge after apply to “no one” (or retain until at least one is in service)—prefer retaining so that when an endpoint comes back in service after full refresh, it can get replayed from last_successful_sequence. So: **no purge** when there is no in-service endpoint for that table (or globally); delta may grow until at least one endpoint is in service again. Document this and add monitoring/alerting on delta size when no in-service endpoints.

**7.2 Last successful sequence set wrong on “in service”**

- **Risk:** Operator sets in service and last_successful_sequence too high (e.g. past what full refresh actually contains). Endpoint misses rows; permanent gap.
- **Mitigation:** (1) “Record current sequence **moments before** full extract starts” and store that as last_successful_sequence when putting the endpoint in service. (2) Make this a single logical step in the CLI/flow: “put in service” = set last_successful_sequence = current max (taken at that moment), then pause for full refresh. (3) Full refresh must complete before unpause; no need to advance last_successful_sequence again after refresh. Reduces operator error.

**7.3 Replay not possible (deltas purged before endpoint catches up)**

- **Risk:** Endpoint was out of service; we purged sequences that it never received; it can never catch up.
- **Mitigation:** (1) Purge only when all **in-service** endpoints have that sequence as successful. (2) When an endpoint is **out of service**, we do **not** require it for purge, so we can purge. (3) When we put it **back in service**, we set last_successful_sequence = current max **at that moment**, then full refresh fills the endpoint with data consistent “up to that point”; after unpause we only send **new** rows (sequence > last_successful_sequence). So we never need to “replay” old rows from deltas for that endpoint—we chose to purge them and accepted that this endpoint will get a full refresh instead. No replay from delta required; full refresh is the catch-up. Document: “Out of service → purge can run; when back in service, full refresh is the only catch-up.”

**7.4 State file corruption or loss**

- **Risk:** Local state (last_successful_sequence, service/admin state) is lost or corrupted; we double-send or skip or purge too early.
- **Mitigation:** (1) Write state atomically (e.g. write to temp file, then rename). (2) Only advance last_successful_sequence **after** successful apply and before (or in same critical section as) marking progress. (3) Consider checksum or duplicate state (e.g. “last N sequences applied” in a small log) so you can detect or repair. (4) Backup state file; document recovery (e.g. restore from backup and optionally set endpoint paused until verified).

**7.5 All endpoints paused or failing (backoff → paused)**

- **Risk:** Every endpoint hits backoff threshold and goes paused; no one is “in service”; purge might be blocked by paused endpoints; delta grows.
- **Mitigation:** (1) **Paused** blocks purge by design (we keep rows for when they unpause). (2) Trip switch: if unprocessed count for a **paused** endpoint exceeds threshold, move it to **out of service** and **alert** (§4); it no longer blocks purge. (3) So: if an endpoint is paused and stays that way with a huge backlog, we eventually flip it to out of service; purge can then run for sequences that in-service endpoints have applied. (4) If **all** endpoints are paused and all exceed trip threshold, they all go out of service (alert each time); then we keep last **N** sequences and purge older ones (§5). So delta growth is bounded and operators are notified.

**7.6 Clock skew / timestamp ordering**

- **Risk:** Timestamps for state changes (connection, service, admin) are used for ordering or TTL; clock skew causes wrong behaviour.
- **Mitigation:** Use monotonic or single-node clock for “state since” timestamps; avoid relying on cross-node time for correctness. Backoff uses elapsed time (e.g. wall clock or monotonic); prefer monotonic for threshold so that clock changes don’t cause early or late transition to paused.

**7.7 Timeout too low → good endpoint marked failing**

- **Risk:** Class or instance timeout is too low; valid requests time out; backoff → paused → trip → out of service; unnecessary full refresh.
- **Mitigation:** (1) Timeouts are configurable per class and overridable per instance (milliseconds). (2) Observability: log timeouts and failure reasons; alert on high timeout rate. (3) Operators can increase timeout or unpause without full refresh if they determine the endpoint is healthy.

**7.8 Full refresh and sync running concurrently**

- **Risk:** Full refresh and sync both write to the same endpoint; inconsistent state or deadlock.
- **Mitigation:** When putting endpoint in service, set it to **paused** so sync does not send while full refresh runs. Unpause only after full refresh completes. Document that full refresh must not run while sync is sending (paused enforces that).

**7.9 Kafka / MS SQL endpoint returns success but doesn’t persist**

- **Risk:** Endpoint acknowledges, we advance last_successful_sequence and purge; data is lost on the endpoint side.
- **Mitigation:** This is inherent to “at-least-once” over the wire. Rely on endpoint durability (Kafka ack after persist; MS SQL commit). Idempotency (re-send same sequence) allows safe replay if we ever add a replay path. No change to state model; document at-least-once and endpoint durability requirements.

**7.10 Config typo: wrong endpoint name in table list**

- **Risk:** Table lists an endpoint that doesn’t exist or is misnamed; sends go nowhere or to wrong place; state store has orphan entries.
- **Mitigation:** Startup validation: every endpoint name referenced in per-table config must exist in endpoint definitions. Fail fast. CLI that alters state should only accept defined endpoint names (and list them).

---

## 8. Agreement summary

- **Retry/backoff:** Exponential (or linear) backoff with configurable initial/max/multiplier; on threshold (e.g. consecutive failures or elapsed time) → **paused**; success resets backoff.
- **Timeouts:** Per-class timeout in ms; per-instance override in ms.
- **Purge:** Only when all **in-service** endpoints have the sequence successful; **paused** blocks purge; **out of service** does not block purge. When **all** endpoints are out of service: keep last **N** sequences (N = trip-switch threshold), purge older ones.
- **Trip switch:** Paused + unprocessed count above threshold → **out of service**; same threshold **N** used for "keep last N" when all are out of service.
- **Alerting:** On **system-driven** transition to **paused** (backoff threshold) or **out of service** (trip switch): run a configurable command once per configured MSISDN, substituting `{msisdn}` and `{message}`.
- **In service after out of service:** Set last_successful_sequence = current max (at that moment), set admin = paused, run full refresh, then admin = normal; no replay from deltas needed.
- **Catastrophic mitigations:** State atomicity; purge rules and “all out of service” behaviour; trip switch to avoid unbounded backlog; alerts on pause/out-of-service; keep-last-N behaviour; validation of endpoint names; timeouts and backoff configurable and observable.

This document can sit in `doc/` and be updated as the implementation and config shape are finalised.
