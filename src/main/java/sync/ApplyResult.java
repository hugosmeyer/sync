package sync;

/**
 * Result of applying one row to an endpoint: success or failure with message.
 */
public final class ApplyResult {
    public final boolean success;
    public final String errorMessage;

    public static ApplyResult ok() {
        return new ApplyResult(true, null);
    }

    public static ApplyResult fail(String errorMessage) {
        return new ApplyResult(false, errorMessage);
    }

    private ApplyResult(boolean success, String errorMessage) {
        this.success = success;
        this.errorMessage = errorMessage;
    }
}
