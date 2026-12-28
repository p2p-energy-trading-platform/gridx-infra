BEGIN;

DO $$
DECLARE
    market_role text := sys_env('MARKET_TICKER_SERVICE_USER');
    ai_role text := sys_env('AI_SERVICE_USER');
BEGIN
    -- Validate the configured service roles.
    IF market_role IS NULL OR ai_role IS NULL
       OR market_role = ai_role THEN
        RAISE EXCEPTION 'Invalid market or AI service role configuration';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_namespace
        WHERE nspname = 'market_data'
          AND pg_get_userbyid(nspowner) = market_role
    ) THEN
        RAISE EXCEPTION 'Unexpected market_data schema ownership';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_roles
        WHERE rolname = ai_role AND NOT rolsuper
    ) THEN
        RAISE EXCEPTION 'Invalid AI service role';
    END IF;

    IF pg_has_role(ai_role, market_role, 'MEMBER') THEN
        RAISE EXCEPTION 'AI role must not inherit the market owner role';
    END IF;

    -- Preserve schema usage without allowing object creation.
    REVOKE ALL ON SCHEMA market_data FROM PUBLIC;

    EXECUTE format(
        'REVOKE ALL ON SCHEMA market_data FROM %I',
        ai_role
    );

    EXECUTE format(
        'GRANT USAGE ON SCHEMA market_data TO %I',
        ai_role
    );

    -- Remove existing broad table permissions.
    EXECUTE format(
        'REVOKE ALL ON ALL TABLES IN SCHEMA market_data FROM PUBLIC, %I',
        ai_role
    );

    -- Restrict access to sequences.
    EXECUTE format(
        'REVOKE ALL ON ALL SEQUENCES IN SCHEMA market_data FROM PUBLIC, %I',
        ai_role
    );

    -- Remove broad default permissions from older deployments.
    EXECUTE format(
        'ALTER DEFAULT PRIVILEGES FOR ROLE %I IN SCHEMA market_data REVOKE ALL ON TABLES FROM PUBLIC, %I',
        market_role, ai_role
    );

    EXECUTE format(
        'ALTER DEFAULT PRIVILEGES FOR ROLE %I IN SCHEMA market_data REVOKE ALL ON SEQUENCES FROM PUBLIC, %I',
        market_role, ai_role
    );

    -- Block execution of existing market functions and procedures.
    EXECUTE format(
        'REVOKE EXECUTE ON ALL ROUTINES IN SCHEMA market_data FROM PUBLIC, %I',
        ai_role
    );

    -- Remove default execution privileges for future market routines.
    EXECUTE format(
        'ALTER DEFAULT PRIVILEGES FOR ROLE %I REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, %I',
        market_role, ai_role
    );

    EXECUTE format(
        'ALTER DEFAULT PRIVILEGES FOR ROLE %I IN SCHEMA market_data REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, %I',
        market_role, ai_role
    );

    -- Explicit read-only allowlist.
    -- Candles may not exist until ticker migrations are applied.
    IF to_regclass('market_data.candles') IS NOT NULL THEN
        EXECUTE format(
            'GRANT SELECT ON TABLE market_data.candles TO %I',
            ai_role
        );
    ELSE
        RAISE NOTICE
            'Candles table not yet created; reapply after ticker migrations';
    END IF;

    RAISE NOTICE 'Market database permissions reconciled';
END $$;

COMMIT;
