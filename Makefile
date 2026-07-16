# Informix → MS SQL sync
# src/ = sources, etc/ = configs, bin/ = run scripts, target/ = build output
# Two-file mode (recommended): CONFIG=etc/static.ini DATABASE=etc/database.ini (keeps credentials out of static)
# Single-file: CONFIG=etc/sync.ini (no DATABASE)

CONFIG   ?= etc/static.ini
DATABASE ?= etc/database.ini
MVN      = mvn -q -f pom.xml

.PHONY: build clean run run-once run-sql run-kafka source-tools test-connect test-harness-generate test-harness-verify test-harness-reverse test-harness-dump-keys jar help

# Test harness: N=count, F=journal file, OUT=output file. Set DEBUG=1 for verbose "why" (e.g. make test-harness-verify F=... DEBUG=1)
TEST_HARNESS_ARGS = $(if $(DEBUG),--debug )--config $(CONFIG) $(if $(DATABASE),--database $(DATABASE))

help:
	@echo "Targets:"
	@echo "  make build         - compile (mvn compile)"
	@echo "  make run-sql       - run MS SQL sync loop (bin/sync-sql)"
	@echo "  make run-kafka     - run Kafka sync loop (bin/sync-kafka)"
	@echo "  make run-once      - run MS SQL sync once and exit"
	@echo "  make source-tools  - source-tools help (ddl, triggers, connect)"
	@echo "  make test-connect  - test Informix + MS SQL connectivity"
	@echo "  make test-harness-generate CONFIG=... DATABASE=... N=n OUT=file  - generate n random I/D/U, write journal"
	@echo "  make test-harness-verify CONFIG=... DATABASE=... F=file          - verify target from journal"
	@echo "  make test-harness-reverse CONFIG=... DATABASE=... F=file OUT=file - reverse on source, write reverse journal"
	@echo "  make test-harness-dump-keys  - print Keys from Informix (vet vs static.ini)"
	@echo "  (test-harness: use DEBUG=1, not --debug — e.g. make test-harness-verify F=file DEBUG=1)"
	@echo "  make jar           - build jar + target/lib/ (run without Maven via bin/*)"
	@echo "  make clean         - remove target/"
	@echo ""
	@echo "Config: CONFIG=$(CONFIG) DATABASE=$(DATABASE)"
	@echo "  Two-file (default): static.ini + database.ini. Single-file: make run DATABASE= CONFIG=etc/sync.ini"
	@echo "  After make jar, bin/sync-sql etc. use java only (no Maven)."

build:
	$(MVN) compile

clean:
	$(MVN) clean
	rm -rf target

RUN_ARGS = --config $(CONFIG) $(if $(DATABASE),--database $(DATABASE))
run-sql:
	$(MVN) compile exec:java -Psync-sql -Dexec.args="$(RUN_ARGS)"

run-kafka:
	$(MVN) compile exec:java -Psync-kafka -Dexec.args="$(RUN_ARGS)"

run: run-sql

run-once:
	$(MVN) compile exec:java -Psync-sql -Dexec.args="$(RUN_ARGS) --once"

source-tools:
	$(MVN) compile exec:java -Psource-tools -Dexec.args="--help"

test-connect:
	$(MVN) compile exec:java -Ptest-connect -Dexec.args="$(RUN_ARGS)"

test-harness-generate:
	$(MVN) compile exec:java -Ptest-harness -Dexec.args="$(TEST_HARNESS_ARGS) generate -n $(N) -o $(OUT)"

test-harness-verify:
	$(MVN) compile exec:java -Ptest-harness -Dexec.args="$(TEST_HARNESS_ARGS) verify -f $(F)"

test-harness-reverse:
	$(MVN) compile exec:java -Ptest-harness -Dexec.args="$(TEST_HARNESS_ARGS) reverse -f $(F) -o $(OUT)"

# Dump primary keys from Informix (vet vs static.ini)
test-harness-dump-keys:
	$(MVN) compile exec:java -Ptest-harness -Dexec.args="$(TEST_HARNESS_ARGS) dump-keys"

jar:
	$(MVN) package -DskipTests
	$(MVN) dependency:copy-dependencies -DoutputDirectory=target/lib -DincludeScope=runtime
	@echo "Jar: target/informix-mssql-sync-1.0-SNAPSHOT.jar (run with working dir = repo root; lib in target/lib)"
