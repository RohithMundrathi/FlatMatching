-- 019_verify_public_form_setup.sql
-- Verification script for public form submission system
-- Run this to check if your database is properly configured

-- ============================================
-- STEP 1: Check if tracking columns exist
-- ============================================

DO $$
DECLARE
    flats_has_public_form BOOLEAN;
    flats_has_submitted_at BOOLEAN;
    tenants_has_public_form BOOLEAN;
    tenants_has_submitted_at BOOLEAN;
BEGIN
    -- Check flats table
    SELECT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'flats' AND column_name = 'submitted_via_public_form'
    ) INTO flats_has_public_form;
    
    SELECT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'flats' AND column_name = 'submitted_at'
    ) INTO flats_has_submitted_at;
    
    -- Check tenants table
    SELECT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'tenants' AND column_name = 'submitted_via_public_form'
    ) INTO tenants_has_public_form;
    
    SELECT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'tenants' AND column_name = 'submitted_at'
    ) INTO tenants_has_submitted_at;
    
    -- Report results
    RAISE NOTICE '=== Column Check Results ===';
    RAISE NOTICE 'flats.submitted_via_public_form: %', CASE WHEN flats_has_public_form THEN '✓ EXISTS' ELSE '✗ MISSING' END;
    RAISE NOTICE 'flats.submitted_at: %', CASE WHEN flats_has_submitted_at THEN '✓ EXISTS' ELSE '✗ MISSING' END;
    RAISE NOTICE 'tenants.submitted_via_public_form: %', CASE WHEN tenants_has_public_form THEN '✓ EXISTS' ELSE '✗ MISSING' END;
    RAISE NOTICE 'tenants.submitted_at: %', CASE WHEN tenants_has_submitted_at THEN '✓ EXISTS' ELSE '✗ MISSING' END;
    
    -- Add missing columns if needed
    IF NOT flats_has_public_form THEN
        EXECUTE 'ALTER TABLE flats ADD COLUMN submitted_via_public_form BOOLEAN DEFAULT false';
        RAISE NOTICE 'Added submitted_via_public_form to flats table';
    END IF;
    
    IF NOT flats_has_submitted_at THEN
        EXECUTE 'ALTER TABLE flats ADD COLUMN submitted_at TIMESTAMPTZ';
        RAISE NOTICE 'Added submitted_at to flats table';
    END IF;
    
    IF NOT tenants_has_public_form THEN
        EXECUTE 'ALTER TABLE tenants ADD COLUMN submitted_via_public_form BOOLEAN DEFAULT false';
        RAISE NOTICE 'Added submitted_via_public_form to tenants table';
    END IF;
    
    IF NOT tenants_has_submitted_at THEN
        EXECUTE 'ALTER TABLE tenants ADD COLUMN submitted_at TIMESTAMPTZ';
        RAISE NOTICE 'Added submitted_at to tenants table';
    END IF;
END $$;

-- ============================================
-- STEP 2: Verify agents table exists
-- ============================================

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'agents') THEN
        RAISE EXCEPTION 'CRITICAL: agents table does not exist! Create it first.';
    ELSE
        RAISE NOTICE '✓ agents table exists';
    END IF;
END $$;

-- ============================================
-- STEP 3: Check RLS status
-- ============================================

DO $$
DECLARE
    flats_rls BOOLEAN;
    tenants_rls BOOLEAN;
    agents_rls BOOLEAN;
BEGIN
    SELECT relrowsecurity INTO flats_rls FROM pg_class WHERE relname = 'flats';
    SELECT relrowsecurity INTO tenants_rls FROM pg_class WHERE relname = 'tenants';
    SELECT relrowsecurity INTO agents_rls FROM pg_class WHERE relname = 'agents';
    
    RAISE NOTICE '=== RLS Status ===';
    RAISE NOTICE 'flats RLS: %', CASE WHEN flats_rls THEN '✓ ENABLED' ELSE '○ DISABLED' END;
    RAISE NOTICE 'tenants RLS: %', CASE WHEN tenants_rls THEN '✓ ENABLED' ELSE '○ DISABLED' END;
    RAISE NOTICE 'agents RLS: %', CASE WHEN agents_rls THEN '✓ ENABLED' ELSE '○ DISABLED' END;
END $$;

-- ============================================
-- STEP 4: List all agents (for testing)
-- ============================================

SELECT 
    id,
    name,
    email,
    role,
    created_at
FROM agents
ORDER BY created_at DESC
LIMIT 10;

-- ============================================
-- STEP 5: Count public form submissions
-- ============================================

SELECT 
    'flats' as table_name,
    COUNT(*) FILTER (WHERE submitted_via_public_form = true) as public_submissions,
    COUNT(*) as total
FROM flats
UNION ALL
SELECT 
    'tenants' as table_name,
    COUNT(*) FILTER (WHERE submitted_via_public_form = true) as public_submissions,
    COUNT(*) as total
FROM tenants;

-- ============================================
-- STEP 6: Create indexes if missing
-- ============================================

CREATE INDEX IF NOT EXISTS idx_flats_public_form 
ON flats(submitted_via_public_form) 
WHERE submitted_via_public_form = true;

CREATE INDEX IF NOT EXISTS idx_tenants_public_form 
ON tenants(submitted_via_public_form) 
WHERE submitted_via_public_form = true;

CREATE INDEX IF NOT EXISTS idx_flats_agent_id ON flats(agent_id);
CREATE INDEX IF NOT EXISTS idx_tenants_agent_id ON tenants(agent_id);

-- ============================================
-- VERIFICATION COMPLETE
-- ============================================

DO $$
BEGIN
    RAISE NOTICE '';
    RAISE NOTICE '============================================';
    RAISE NOTICE 'VERIFICATION COMPLETE';
    RAISE NOTICE '============================================';
    RAISE NOTICE '';
    RAISE NOTICE 'If all checks passed, your database is ready for public form submissions!';
    RAISE NOTICE '';
    RAISE NOTICE 'Next steps:';
    RAISE NOTICE '1. Deploy the submit-agent-form Edge Function';
    RAISE NOTICE '2. Set SUPABASE_SERVICE_ROLE_KEY as a secret';
    RAISE NOTICE '3. Test with: /form/owner/{agent_id} or /form/tenant/{agent_id}';
    RAISE NOTICE '';
END $$;

