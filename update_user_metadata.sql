-- Update user metadata for existing users
-- First create users manually in Supabase Dashboard (Authentication → Users)
-- Then run this script to add their metadata

UPDATE auth.users 
SET raw_user_meta_data = '{"agent_id": "11111111-1111-1111-1111-111111111111", "role": "agent", "name": "Rajesh Kumar"}'
WHERE email = 'rajesh.kumar@gmail.com';

UPDATE auth.users 
SET raw_user_meta_data = '{"agent_id": "22222222-2222-2222-2222-222222222222", "role": "agent", "name": "Priya Sharma"}'
WHERE email = 'priya.sharma@gmail.com';

UPDATE auth.users 
SET raw_user_meta_data = '{"agent_id": "33333333-3333-3333-3333-333333333333", "role": "agent", "name": "Amit Patel"}'
WHERE email = 'amit.patel@gmail.com';

UPDATE auth.users 
SET raw_user_meta_data = '{"agent_id": "44444444-4444-4444-4444-444444444444", "role": "agent", "name": "Sneha Reddy"}'
WHERE email = 'sneha.reddy@gmail.com';

-- Verify the metadata was updated correctly
SELECT 
  email,
  created_at,
  email_confirmed_at,
  raw_user_meta_data->>'agent_id' as agent_id,
  raw_user_meta_data->>'role' as role,
  raw_user_meta_data->>'name' as name
FROM auth.users 
WHERE email IN (
  'rajesh.kumar@gmail.com',
  'priya.sharma@gmail.com', 
  'amit.patel@gmail.com',
  'sneha.reddy@gmail.com'
);
