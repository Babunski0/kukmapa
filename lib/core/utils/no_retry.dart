/// Riverpod `retry` policy for providers that read bundled assets: a broken
/// asset will not fix itself, so fail at once and show the error.
Duration? noRetry(int retryCount, Object error) => null;
