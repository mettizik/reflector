# Resolves BUILD_ID and BUILD_TIME, the identifier shown in the app settings. Sourced by the build scripts.
# BUILD_ID comes from the environment, else from the Cloudflare commit, else "dev".
cf_sha=${CF_PAGES_COMMIT_SHA:-}
BUILD_ID=${BUILD_ID:-${cf_sha:0:7}}
BUILD_ID=${BUILD_ID:-dev}
BUILD_TIME=${BUILD_TIME:-$(date -u '+%Y-%m-%d %H:%M UTC')}
