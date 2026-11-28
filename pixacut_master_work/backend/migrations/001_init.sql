CREATE TABLE IF NOT EXISTS pixcut_users (
 uid TEXT PRIMARY KEY, email TEXT, created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS pixcut_trial_usage (
 uid TEXT NOT NULL REFERENCES pixcut_users(uid) ON DELETE CASCADE,
 feature TEXT NOT NULL CHECK(feature IN ('filters','effects','animations','audio')),
 successful_uses INTEGER NOT NULL DEFAULT 0 CHECK(successful_uses >= 0),
 updated_at TIMESTAMPTZ NOT NULL DEFAULT now(), PRIMARY KEY(uid,feature)
);
CREATE TABLE IF NOT EXISTS pixcut_device_trial_usage (
 device_hash TEXT NOT NULL, feature TEXT NOT NULL CHECK(feature IN ('filters','effects','animations','audio')), successful_uses INTEGER NOT NULL DEFAULT 0 CHECK(successful_uses BETWEEN 0 AND 20), updated_at TIMESTAMPTZ NOT NULL DEFAULT now(), PRIMARY KEY(device_hash,feature)
);
CREATE TABLE IF NOT EXISTS pixcut_trial_grants (
 token_hash TEXT PRIMARY KEY, uid TEXT NOT NULL REFERENCES pixcut_users(uid) ON DELETE CASCADE, project_id TEXT NOT NULL, operation_id TEXT NOT NULL, device_hash TEXT NOT NULL, feature TEXT NOT NULL, use_number INTEGER NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now(), UNIQUE(uid,project_id,operation_id)
);
CREATE TABLE IF NOT EXISTS pixcut_entitlements (
 uid TEXT PRIMARY KEY REFERENCES pixcut_users(uid) ON DELETE CASCADE,
 pro_until TIMESTAMPTZ, status TEXT NOT NULL DEFAULT 'free', source TEXT, updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS pixcut_payments (
 tx_id TEXT PRIMARY KEY, uid TEXT NOT NULL REFERENCES pixcut_users(uid) ON DELETE CASCADE, amount NUMERIC NOT NULL,
 currency TEXT NOT NULL, status TEXT NOT NULL, plan TEXT NOT NULL, created_at TIMESTAMPTZ DEFAULT now(), verified_at TIMESTAMPTZ
);
CREATE TABLE IF NOT EXISTS pixcut_assets (
 id UUID PRIMARY KEY, uid TEXT NOT NULL REFERENCES pixcut_users(uid) ON DELETE CASCADE, filename TEXT NOT NULL, mime TEXT NOT NULL, size_bytes BIGINT NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS pixcut_render_jobs (
 id UUID PRIMARY KEY, uid TEXT NOT NULL REFERENCES pixcut_users(uid) ON DELETE CASCADE, status TEXT NOT NULL,
 error_code TEXT, output_path TEXT, created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS render_jobs_uid_created ON pixcut_render_jobs(uid,created_at DESC);

-- Idempotent successful trial applications. A retry for the same project operation
-- returns the original grant and does not spend another use.
CREATE TABLE IF NOT EXISTS pixcut_trial_operation_usage (
 uid TEXT NOT NULL REFERENCES pixcut_users(uid) ON DELETE CASCADE,
 project_id TEXT NOT NULL,
 operation_id TEXT NOT NULL,
 feature TEXT NOT NULL CHECK(feature IN ('filters','effects','animations','audio')),
 use_number INTEGER NOT NULL,
 trial_available BOOLEAN NOT NULL,
 grant_token TEXT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 PRIMARY KEY(uid, project_id, operation_id, feature)
);
