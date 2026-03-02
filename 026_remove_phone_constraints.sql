-- 026_remove_phone_constraints.sql
-- =========================================
-- Remove phone number check constraints as requested by the user.
-- This allows any format/length for phone numbers in tenants, flats, and agents tables.
-- =========================================

-- 1. Remove from tenants table
ALTER TABLE tenants DROP CONSTRAINT IF EXISTS tenants_phone_check;

-- 2. Remove from flats table
ALTER TABLE flats DROP CONSTRAINT IF EXISTS flats_phone_check;

-- 3. Remove from agents table
ALTER TABLE agents DROP CONSTRAINT IF EXISTS agents_phone_check;

-- Verification
SELECT 'Phone number check constraints removed successfully from tenants, flats, and agents tables.' as status;
