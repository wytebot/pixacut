-- Allow the 'stickers' trial feature. 001 only allowed filters/effects/animations/audio,
-- so every premium-sticker trial insert failed with a CHECK violation.
DO $$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT c.conname, c.conrelid::regclass::text AS tbl
    FROM pg_constraint c
    WHERE c.contype='c'
      AND c.conrelid::regclass::text IN ('pixcut_trial_usage','pixcut_device_trial_usage','pixcut_trial_operation_usage')
      AND pg_get_constraintdef(c.oid) ILIKE '%feature%'
  LOOP
    EXECUTE format('ALTER TABLE %s DROP CONSTRAINT %I', r.tbl, r.conname);
  END LOOP;
END $$;
ALTER TABLE pixcut_trial_usage ADD CONSTRAINT pixcut_trial_usage_feature_chk CHECK(feature IN ('filters','effects','animations','stickers','audio'));
ALTER TABLE pixcut_device_trial_usage ADD CONSTRAINT pixcut_device_trial_usage_feature_chk CHECK(feature IN ('filters','effects','animations','stickers','audio'));
ALTER TABLE pixcut_trial_operation_usage ADD CONSTRAINT pixcut_trial_operation_usage_feature_chk CHECK(feature IN ('filters','effects','animations','stickers','audio'));
