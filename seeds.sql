-- seed_complete.sql
-- Complete seed data with cleanup and subscriptions

-- =========================================
-- 0. DELETE EXISTING SEED DATA (IN REVERSE ORDER)
-- =========================================

-- Delete in reverse dependency order to avoid foreign key violations
DELETE FROM payment_history;
DELETE FROM subscriptions;
DELETE FROM subscription_plans WHERE id = '00000000-0000-0000-0000-000000000001';
DELETE FROM match_results;
DELETE FROM contact_submissions;
DELETE FROM transactions;
DELETE FROM audit_log;
DELETE FROM staging_intakes;
DELETE FROM tenants;
DELETE FROM flats;
DELETE FROM agents WHERE id IN (
  'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f',
  '4c3084d6-42c6-418d-be32-bca8aa5a7593',
  'b5d69aec-db9c-4c3e-997c-7e619e02dec7',
  'd0014c51-a601-4c2e-becf-34eb611874e2',
);

-- =========================================
-- 1. INSERT AGENTS
-- =========================================

INSERT INTO agents (id, email, name, phone, commission_rate, status) VALUES
('ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', 'rajesh.kumar@gmail.com', 'Rajesh Kumar', '+919876543210', 5.00, 'active'),
('4c3084d6-42c6-418d-be32-bca8aa5a7593', 'priya.sharma@gmail.com', 'Priya Sharma', '+919876543211', 4.50, 'active'),
('b5d69aec-db9c-4c3e-997c-7e619e02dec7', 'amit.patel@gmail.com', 'Amit Patel', '+919876543212', 6.00, 'active'),
('d0014c51-a601-4c2e-becf-34eb611874e2', 'sneha.reddy@gmail.com', 'Sneha Reddy', '+919876543213', 5.50, 'active')
ON CONFLICT (id) DO NOTHING;

-- =========================================
-- 2. INSERT FLATS FOR AGENT 1 (Rajesh Kumar - Hyderabad)
-- =========================================

INSERT INTO flats (id, agent_id, flat_no, bhk_type, rent, sft, facing, location, address, amenities, available, notes) VALUES
-- 1–8 (your original 8)
('f1111111-1111-1111-1111-111111111111', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '101', 2, 25000, 1200, 'E', 'Jubilee Hills', 'Road No 36, Jubilee Hills, Hyderabad', ARRAY['parking', 'lift', 'security'], true, 'Recently renovated, close to metro'),
('f1111111-1111-1111-1111-111111111112', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '202', 3, 45000, 1800, 'N', 'Banjara Hills', 'Road No 12, Banjara Hills, Hyderabad', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Premium apartment with clubhouse'),
('f1111111-1111-1111-1111-111111111113', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '303', 2, 22000, 1100, 'S', 'Gachibowli', 'Financial District, Gachibowli, Hyderabad', ARRAY['parking', 'lift'], true, 'Near tech parks'),
('f1111111-1111-1111-1111-111111111114', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '404', 1, 15000, 650, 'W', 'Kukatpally', 'KPHB Colony, Kukatpally, Hyderabad', ARRAY['parking'], true, 'Compact 1BHK for bachelors'),
('f1111111-1111-1111-1111-111111111115', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '505', 3, 50000, 2000, 'NE', 'Madhapur', 'Hitech City Road, Madhapur, Hyderabad', ARRAY['parking', 'lift', 'gym', 'security', 'garden'], true, 'Luxury flat with all amenities'),
('f1111111-1111-1111-1111-111111111116', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '606', 2, 28000, 1300, 'E', 'Kondapur', 'Aparna Sarovar, Kondapur, Hyderabad', ARRAY['parking', 'lift', 'pool'], false, 'Currently occupied until March'),
('f1111111-1111-1111-1111-111111111117', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '707', 4, 75000, 2500, 'N', 'Jubilee Hills', 'Road No 45, Jubilee Hills, Hyderabad', ARRAY['parking', 'lift', 'gym', 'pool', 'security'], true, 'Penthouse with terrace'),
('f1111111-1111-1111-1111-111111111118', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '808', 2, 20000, 1000, 'S', 'Miyapur', 'BHEL Township, Miyapur, Hyderabad', ARRAY['parking', 'security'], true, 'Family-friendly community'),

-- 9–32 (24 new flats)
('f1111111-1111-1111-1111-111111111119', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '909', 3, 42000, 1700, 'E', 'Madhapur', 'Image Gardens Road, Madhapur', ARRAY['parking', 'lift', 'security'], true, 'Close to IT offices'),
('f1111111-1111-1111-1111-111111111120', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1101', 2, 26000, 1250, 'W', 'Kondapur', 'Botanical Garden Road, Kondapur', ARRAY['parking', 'lift'], true, 'Great sunlight and ventilation'),
('f1111111-1111-1111-1111-111111111121', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1202', 1, 14000, 600, 'N', 'Miyapur', 'RTC Colony, Miyapur', ARRAY['parking'], false, 'Tenant vacating next month'),
('f1111111-1111-1111-1111-111111111122', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1303', 3, 48000, 1850, 'S', 'Gachibowli', 'Waverock Road, Gachibowli', ARRAY['parking', 'lift', 'gym'], true, 'Perfect for corporate employees'),
('f1111111-1111-1111-1111-111111111123', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1404', 2, 23000, 1150, 'NE', 'KPHB', 'KPHB Phase 5, Kukatpally', ARRAY['parking', 'security'], true, 'Close to Forum Mall'),
('f1111111-1111-1111-1111-111111111124', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1505', 4, 80000, 2600, 'E', 'Banjara Hills', 'Road No 10, Banjara Hills', ARRAY['parking', 'lift', 'pool', 'gym', 'security'], true, 'Ultra luxury with private lobby'),
('f1111111-1111-1111-1111-111111111125', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1606', 2, 27000, 1250, 'W', 'Manikonda', 'Alkapur Township, Manikonda', ARRAY['parking', 'lift'], true, 'New construction'),
('f1111111-1111-1111-1111-111111111126', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1707', 3, 46000, 1750, 'N', 'Toli Chowki', 'Seven Tombs Road, Toli Chowki', ARRAY['parking', 'security'], false, 'Owner-occupied currently'),
('f1111111-1111-1111-1111-111111111127', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1808', 2, 24000, 1100, 'S', 'Attapur', 'Pillar No 143, Attapur', ARRAY['parking', 'lift'], true, 'Affordable and spacious'),
('f1111111-1111-1111-1111-111111111128', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '1909', 1, 13000, 550, 'E', 'Mehdipatnam', 'Humayun Nagar, Mehdipatnam', ARRAY['parking'], true, 'Ideal for students'),
('f1111111-1111-1111-1111-111111111129', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2001', 2, 26000, 1250, 'W', 'Gachibowli', 'Near Care Hospital, Gachibowli', ARRAY['parking', 'lift'], true, 'Prime location'),
('f1111111-1111-1111-1111-111111111130', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2102', 3, 39000, 1600, 'NE', 'Madhapur', 'Inorbit Mall Road, Madhapur', ARRAY['parking', 'lift', 'gym'], true, 'Close to malls'),
('f1111111-1111-1111-1111-111111111131', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2203', 2, 23000, 1100, 'S', 'Kukatpally', 'Metro Station Road, KPHB', ARRAY['parking'], true, 'Walkable to metro'),
('f1111111-1111-1111-1111-111111111132', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2304', 3, 48000, 1900, 'E', 'Banjara Hills', 'Road No 2, Banjara Hills', ARRAY['parking', 'lift', 'security'], true, 'High-end interior'),
('f1111111-1111-1111-1111-111111111133', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2405', 2, 25000, 1200, 'N', 'Manikonda', 'Puppalaguda Road, Manikonda', ARRAY['parking', 'lift'], false, 'Being repainted'),
('f1111111-1111-1111-1111-111111111134', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2506', 1, 16000, 700, 'W', 'Ameerpet', 'SR Nagar, Ameerpet', ARRAY['parking'], true, 'Budget friendly'),
('f1111111-1111-1111-1111-111111111135', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2607', 4, 70000, 2300, 'S', 'Gachibowli', 'Nanakramguda, Financial District', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Corporate luxury flat'),
('f1111111-1111-1111-1111-111111111136', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2708', 2, 21000, 1000, 'NE', 'Kothaguda', 'Hitech City Flyover Road, Kothaguda', ARRAY['parking'], true, 'Very accessible'),
('f1111111-1111-1111-1111-111111111137', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2809', 3, 43000, 1750, 'E', 'Madhapur', 'DLF Road, Madhapur', ARRAY['parking', 'lift', 'security'], true, 'Great location'),
('f1111111-1111-1111-1111-111111111138', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '2901', 1, 12000, 500, 'N', 'Erragadda', 'Erragadda Main Road', ARRAY['parking'], true, 'Affordable'),
('f1111111-1111-1111-1111-111111111139', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '3002', 2, 27000, 1300, 'W', 'Kondapur', 'RTO Office Road, Kondapur', ARRAY['parking', 'lift'], true, 'Good value apartment'),
('f1111111-1111-1111-1111-111111111140', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '3103', 3, 50000, 1850, 'S', 'Jubilee Hills', 'Road No 68, Jubilee Hills', ARRAY['parking', 'lift', 'gym'], false, 'Currently under maintenance'),
('f1111111-1111-1111-1111-111111111141', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '3204', 2, 24000, 1150, 'NE', 'Madhapur', 'CGI Road, Madhapur', ARRAY['parking', 'lift'], true, 'Close to restaurants'),
('f1111111-1111-1111-1111-111111111142', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '3305', 3, 46000, 1700, 'E', 'Gachibowli', 'Near Infosys Campus, Gachibowli', ARRAY['parking', 'security'], true, 'Corporate friendly'),
('f1111111-1111-1111-1111-111111111143', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '3406', 2, 22000, 1050, 'W', 'Kukatpally', 'Vivekananda Nagar, Kukatpally', ARRAY['parking'], true, 'Good ventilation'),
('f1111111-1111-1111-1111-111111111144', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '3507', 1, 15000, 650, 'S', 'Miyapur', 'Hafeezpet Road, Miyapur', ARRAY['parking'], false, 'Vacant soon'),
('f1111111-1111-1111-1111-111111111145', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '3608', 4, 72000, 2400, 'N', 'Banjara Hills', 'Road No 14, Banjara Hills', ARRAY['parking', 'lift', 'gym', 'pool', 'security'], true, 'Premium living'),
('f1111111-1111-1111-1111-111111111146', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '3709', 2, 25000, 1200, 'E', 'Manikonda', 'Puppalaguda Main Road, Manikonda', ARRAY['parking'], true, 'Peaceful locality')
ON CONFLICT (id) DO NOTHING;

-- =========================================
-- 3. INSERT FLATS FOR AGENT 2 (Priya Sharma - Bangalore)
-- =========================================

INSERT INTO flats (id, agent_id, flat_no, bhk_type, rent, sft, facing, location, address, amenities, available, notes) VALUES
-- 1–6 (your provided 6)
('f2222222-2222-2222-2222-222222222221', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'A-101', 2, 30000, 1250, 'E', 'Whitefield', 'Brigade Meadows, Whitefield, Bangalore', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Near tech parks, fully furnished'),
('f2222222-2222-2222-2222-222222222222', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'B-202', 3, 55000, 1900, 'N', 'Koramangala', '5th Block, Koramangala, Bangalore', ARRAY['parking', 'lift', 'security'], true, 'Prime location, restaurants nearby'),
('f2222222-2222-2222-2222-222222222223', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'C-303', 1, 18000, 700, 'W', 'Electronic City', 'Phase 1, Electronic City, Bangalore', ARRAY['parking', 'lift'], true, 'Budget-friendly, bachelor-friendly'),
('f2222222-2222-2222-2222-222222222224', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'D-404', 2, 35000, 1400, 'S', 'Indiranagar', '100 Feet Road, Indiranagar, Bangalore', ARRAY['parking', 'lift', 'gym'], true, 'Spacious balcony, pet-friendly'),
('f2222222-2222-2222-2222-222222222225', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'E-505', 3, 48000, 1750, 'E', 'HSR Layout', 'Sector 1, HSR Layout, Bangalore', ARRAY['parking', 'lift', 'pool', 'garden'], true, 'Family apartment with play area'),
('f2222222-2222-2222-2222-222222222226', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'F-606', 4, 80000, 2600, 'NE', 'JP Nagar', 'Phase 7, JP Nagar, Bangalore', ARRAY['parking', 'lift', 'gym', 'pool', 'security', 'clubhouse'], true, 'Luxury duplex with modern interiors'),

-- 7–30 (24 new records)
('f2222222-2222-2222-2222-222222222227', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'G-707', 2, 32000, 1300, 'E', 'Marathahalli', 'Near Kalamandir, Marathahalli', ARRAY['parking', 'lift'], true, 'Close to ORR'),
('f2222222-2222-2222-2222-222222222228', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'H-808', 3, 52000, 1800, 'N', 'Sarjapur Road', 'Doddakannelli, Sarjapur Road', ARRAY['parking', 'gym', 'pool'], true, 'New gated community'),
('f2222222-2222-2222-2222-222222222229', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'I-909', 1, 17000, 650, 'S', 'BTM Layout', '1st Stage, BTM Layout', ARRAY['parking'], true, 'Ideal for singles'),
('f2222222-2222-2222-2222-222222222230', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'J-1101', 2, 33000, 1200, 'W', 'Hebbal', 'Near Manyata Tech Park, Hebbal', ARRAY['parking', 'lift', 'security'], true, 'Very near Manyata'),
('f2222222-2222-2222-2222-222222222231', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'K-1202', 3, 54000, 1850, 'E', 'Whitefield', 'ECC Road, Whitefield', ARRAY['parking', 'lift', 'gym'], true, 'Premium tower'),
('f2222222-2222-2222-2222-222222222232', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'L-1303', 2, 29000, 1150, 'NE', 'Kammanahalli', 'HRBR Layout, Kammanahalli', ARRAY['parking'], true, 'Good connectivity'),
('f2222222-2222-2222-2222-222222222233', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'M-1404', 1, 16000, 600, 'N', 'Yelahanka', 'Allalasandra, Yelahanka', ARRAY['parking'], false, 'Vacant from next month'),
('f2222222-2222-2222-2222-222222222234', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'N-1505', 3, 50000, 1750, 'S', 'Malleswaram', '18th Cross, Malleswaram', ARRAY['parking', 'lift'], true, 'Close to Mantri Mall'),
('f2222222-2222-2222-2222-222222222235', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'O-1606', 2, 31000, 1250, 'E', 'Ulsoor', 'Near Ulsoor Lake, Ulsoor', ARRAY['parking', 'security'], true, 'Lake view apartment'),
('f2222222-2222-2222-2222-222222222236', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'P-1707', 4, 85000, 2800, 'W', 'Richmond Town', 'Langford Road, Richmond Town', ARRAY['parking', 'lift', 'gym', 'pool', 'clubhouse'], true, 'Premium luxury living'),
('f2222222-2222-2222-2222-222222222237', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'Q-1808', 2, 27000, 1100, 'N', 'KR Puram', 'Tin Factory Junction, KR Puram', ARRAY['parking'], true, 'Affordable 2BHK'),
('f2222222-2222-2222-2222-222222222238', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'R-1909', 3, 45000, 1650, 'S', 'Bannerghatta Road', 'Near Meenakshi Mall, Bannerghatta', ARRAY['parking', 'lift'], true, 'Near schools and malls'),
('f2222222-2222-2222-2222-222222222239', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'S-2001', 1, 15000, 550, 'E', 'HSR Layout', 'Sector 7, HSR Layout', ARRAY['parking'], true, 'Ideal for IT professionals'),
('f2222222-2222-2222-2222-222222222240', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'T-2102', 2, 32000, 1200, 'NE', 'Koramangala', '6th Block, Koramangala', ARRAY['parking', 'lift'], true, 'Walkable to Forum Mall'),
('f2222222-2222-2222-2222-222222222241', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'U-2203', 3, 55000, 1900, 'N', 'Indiranagar', '12th Main Road, Indiranagar', ARRAY['parking', 'lift', 'gym'], false, 'Currently being refurbished'),
('f2222222-2222-2222-2222-222222222242', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'V-2304', 2, 28000, 1150, 'S', 'Brookefield', 'AECS Layout, Brookefield', ARRAY['parking'], true, 'Close to malls'),
('f2222222-2222-2222-2222-222222222243', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'W-2405', 1, 17000, 650, 'W', 'Kundalahalli', 'near Hypercity, Kundalahalli', ARRAY['parking'], true, 'Good for bachelors'),
('f2222222-2222-2222-2222-222222222244', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'X-2506', 3, 48000, 1800, 'E', 'Jayanagar', '4th Block, Jayanagar', ARRAY['parking', 'lift', 'security'], true, 'Family-friendly area'),
('f2222222-2222-2222-2222-222222222245', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'Y-2607', 2, 30000, 1200, 'N', 'Banashankari', '2nd Stage, Banashankari', ARRAY['parking'], false, 'Owner-occupied temporarily'),
('f2222222-2222-2222-2222-222222222246', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'Z-2708', 4, 78000, 2550, 'S', 'MG Road', 'Trinity Circle, MG Road', ARRAY['parking', 'gym', 'pool'], true, 'High-end city living'),
('f2222222-2222-2222-2222-222222222247', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'AA-2809', 2, 26000, 1100, 'W', 'Domlur', 'Indiranagar 100 Ft Road, Domlur', ARRAY['parking'], true, 'Great connectivity'),
('f2222222-2222-2222-2222-222222222248', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'AB-2901', 1, 16000, 580, 'NE', 'Murugeshpalya', 'Wind Tunnel Road, Murugeshpalya', ARRAY['parking'], true, 'Affordable and central'),
('f2222222-2222-2222-2222-222222222249', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'AC-3002', 3, 47000, 1750, 'S', 'Vijayanagar', '2nd Stage, Vijayanagar', ARRAY['parking', 'lift'], true, 'Calm residential area'),
('f2222222-2222-2222-2222-222222222250', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'AD-3103', 2, 29000, 1150, 'E', 'Hoodi', 'Hoodi Circle, Bangalore', ARRAY['parking'], true, 'Near metro'),
('f2222222-2222-2222-2222-222222222251', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'AE-3204', 4, 76000, 2500, 'W', 'Lavelle Road', 'Near UB City, Lavelle Road', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Super premium area'),
('f2222222-2222-2222-2222-222222222252', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'AF-3305', 2, 25000, 1050, 'N', 'Rajajinagar', '4th Block, Rajajinagar', ARRAY['parking'], true, 'Very well connected'),
('f2222222-2222-2222-2222-222222222253', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 'AG-3406', 3, 43000, 1650, 'S', 'Nagarbhavi', 'BDA Layout, Nagarbhavi', ARRAY['parking'], true, 'Spacious rooms')
ON CONFLICT (id) DO NOTHING;


-- =========================================
-- 4. INSERT FLATS FOR AGENT 3 (Amit Patel - Pune)
-- =========================================

INSERT INTO flats (id, agent_id, flat_no, bhk_type, rent, sft, facing, location, address, amenities, available, notes) VALUES
('f3333333-3333-3333-3333-333333333331', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '101', 2, 22000, 1100, 'N', 'Hinjewadi', 'Phase 1, Hinjewadi, Pune', ARRAY['parking', 'lift', 'security'], true, 'IT park nearby, good connectivity'),
('f3333333-3333-3333-3333-333333333332', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '202', 3, 40000, 1700, 'E', 'Koregaon Park', 'North Main Road, Koregaon Park, Pune', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Premium locality, expat-friendly'),
('f3333333-3333-3333-3333-333333333333', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '303', 1, 12000, 600, 'S', 'Wakad', 'Shankar Kalat Nagar, Wakad, Pune', ARRAY['parking'], true, 'Affordable, student-friendly'),
('f3333333-3333-3333-3333-333333333334', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '404', 2, 28000, 1300, 'W', 'Baner', 'Sus Road, Baner, Pune', ARRAY['parking', 'lift', 'gym'], true, 'Modern amenities, close to malls'),
('f3333333-3333-3333-3333-333333333335', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '505', 3, 45000, 1850, 'N', 'Viman Nagar', 'Airport Road, Viman Nagar, Pune', ARRAY['parking', 'lift', 'security', 'garden'], true, 'Near airport, quiet neighborhood'),

('f3333333-3333-3333-3333-333333333336', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '606', 2, 26000, 1200, 'E', 'Kothrud', 'Paud Road, Kothrud, Pune', ARRAY['parking', 'lift'], true, 'Close to educational institutes'),
('f3333333-3333-3333-3333-333333333337', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '707', 1, 15000, 650, 'S', 'Pimple Saudagar', 'Kate Wasti, Pimple Saudagar, Pune', ARRAY['parking'], true, 'Ideal for singles or couples'),
('f3333333-3333-3333-3333-333333333338', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '808', 3, 38000, 1600, 'NE', 'Magarpatta City', 'Cybercity, Magarpatta, Pune', ARRAY['parking', 'lift', 'gym', 'security'], true, 'Gated community with IT hubs'),
('f3333333-3333-3333-3333-333333333339', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '909', 2, 24000, 1000, 'W', 'Aundh', 'DP Road, Aundh, Pune', ARRAY['parking', 'lift'], true, 'Popular residential area'),
('f3333333-3333-3333-3333-33333333333A', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1101', 4, 60000, 2300, 'N', 'Kalyani Nagar', 'Central Avenue, Kalyani Nagar, Pune', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'High-end premium apartment'),

('f3333333-3333-3333-3333-33333333333B', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1202', 2, 27000, 1150, 'SE', 'Balewadi', 'Balewadi High Street, Pune', ARRAY['parking', 'lift', 'security'], true, 'Near stadium & eateries'),
('f3333333-3333-3333-3333-33333333333C', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1303', 3, 42000, 1750, 'E', 'Hadapsar', 'Sasane Nagar, Hadapsar, Pune', ARRAY['parking', 'lift', 'gym'], true, 'Well connected to workplaces'),
('f3333333-3333-3333-3333-33333333333D', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1404', 1, 16000, 700, 'W', 'Chinchwad', 'Near Auto Cluster, Chinchwad, Pune', ARRAY['parking'], true, 'Good for working professionals'),
('f3333333-3333-3333-3333-33333333333E', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1505', 2, 30000, 1250, 'N', 'Bavdhan', 'Near NDA Road, Bavdhan, Pune', ARRAY['parking', 'lift'], true, 'Quiet green area'),
('f3333333-3333-3333-3333-33333333333F', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1606', 3, 46000, 1850, 'S', 'Kharadi', 'EON IT Park Road, Kharadi, Pune', ARRAY['parking', 'lift', 'gym'], true, 'Very close to EON IT Park'),

('f3333333-3333-3333-3333-333333333340', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1707', 2, 25000, 1150, 'NE', 'Pashan', 'Pashan-Sus Road, Pune', ARRAY['parking', 'lift'], true, 'Calm residential locality'),
('f3333333-3333-3333-3333-333333333341', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1808', 1, 14000, 580, 'E', 'Ravet', 'DY Patil College Road, Ravet, Pune', ARRAY['parking'], true, 'Student-friendly area'),
('f3333333-3333-3333-3333-333333333342', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '1909', 3, 39000, 1650, 'NW', 'Handewadi', 'Undri Road, Handewadi, Pune', ARRAY['parking', 'security'], true, 'Quiet and upcoming area'),
('f3333333-3333-3333-3333-333333333343', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2001', 2, 28000, 1200, 'N', 'Lohegaon', 'Dhanori-Lohegaon Road, Pune', ARRAY['parking', 'lift'], true, 'Near airport & schools'),
('f3333333-3333-3333-3333-333333333344', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2102', 4, 58000, 2400, 'W', 'Baner Pashan Link Road', 'Near Highway, Pune', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Large family apartment'),

('f3333333-3333-3333-3333-333333333345', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2203', 2, 26000, 1180, 'S', 'Warje', 'Karve Nagar Road, Warje, Pune', ARRAY['parking'], true, 'Affordable & well connected'),
('f3333333-3333-3333-3333-333333333346', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2304', 3, 41000, 1680, 'E', 'Katraj', 'Lake Road, Katraj, Pune', ARRAY['parking', 'security'], true, 'Great for families'),
('f3333333-3333-3333-3333-333333333347', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2405', 1, 13000, 600, 'W', 'Nigdi', 'Bhakti Shakti Road, Nigdi, Pune', ARRAY['parking'], true, 'Budget option'),
('f3333333-3333-3333-3333-333333333348', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2506', 2, 29000, 1250, 'NE', 'Karvenagar', 'Cummins College Road, Pune', ARRAY['parking', 'lift'], true, 'Very safe area'),
('f3333333-3333-3333-3333-333333333349', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2607', 3, 44000, 1780, 'N', 'Shivajinagar', 'Fergusson College Road, Pune', ARRAY['parking', 'lift', 'gym'], true, 'Central Pune'),

('f3333333-3333-3333-3333-33333333334A', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2708', 2, 30000, 1300, 'S', 'Erandwane', 'Law College Road, Pune', ARRAY['parking', 'lift'], true, 'Prime residential'),
('f3333333-3333-3333-3333-33333333334B', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2809', 1, 12500, 580, 'E', 'Narhe', 'Pune-Bangalore Highway, Narhe', ARRAY['parking'], true, 'Budget-friendly'),
('f3333333-3333-3333-3333-33333333334C', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '2901', 4, 62000, 2500, 'W', 'Wanowrie', 'NIBM Road, Wanowrie, Pune', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Premium gated community'),
('f3333333-3333-3333-3333-33333333334D', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '3002', 3, 48000, 1900, 'NE', 'Model Colony', 'FC Road Extension, Pune', ARRAY['parking', 'lift', 'security'], true, 'Close to Shivajinagar & FC Road'),
('f3333333-3333-3333-3333-33333333334E', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '3103', 2, 26000, 1150, 'N', 'Pimpri', 'Old Mumbai-Pune Highway, Pimpri', ARRAY['parking', 'lift'], true, 'Good community living'),

('f3333333-3333-3333-3333-33333333334F', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '3204', 3, 43000, 1700, 'S', 'Dhanori', 'Dhanori-Lohegaon Road, Pune', ARRAY['parking', 'security'], true, 'Upcoming residential hub')
ON CONFLICT (id) DO NOTHING;


-- =========================================
-- 5. INSERT FLATS FOR AGENT 4 (Sneha Reddy - Mumbai)
-- =========================================

INSERT INTO flats (id, agent_id, flat_no, bhk_type, rent, sft, facing, location, address, amenities, available, notes) VALUES
('f4444444-4444-4444-4444-444444444441', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'A-201', 2, 55000, 1100, 'E', 'Andheri West', 'SV Road, Andheri West, Mumbai', ARRAY['parking', 'lift', 'security'], true, 'Metro connectivity, central location'),
('f4444444-4444-4444-4444-444444444442', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'B-302', 3, 85000, 1600, 'N', 'Powai', 'Hiranandani Gardens, Powai, Mumbai', ARRAY['parking', 'lift', 'gym', 'pool', 'clubhouse'], true, 'Premium gated community'),
('f4444444-4444-4444-4444-444444444443', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'C-103', 1, 35000, 550, 'S', 'Goregaon East', 'Film City Road, Goregaon East, Mumbai', ARRAY['parking', 'lift'], true, 'Compact, fully furnished'),
('f4444444-4444-4444-4444-444444444444', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'D-404', 2, 60000, 1200, 'W', 'Bandra West', 'Linking Road, Bandra West, Mumbai', ARRAY['parking', 'lift', 'gym'], true, 'Prime Bandra location, sea-facing'),
('f4444444-4444-4444-4444-444444444445', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'E-505', 4, 120000, 2200, 'NE', 'Worli', 'Prabhadevi, Worli, Mumbai', ARRAY['parking', 'lift', 'gym', 'pool', 'security', 'concierge'], true, 'Ultra-luxury with sea view'),

('f4444444-4444-4444-4444-444444444446', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'F-606', 2, 50000, 1000, 'N', 'Malad West', 'Chincholi Bunder Road, Malad West, Mumbai', ARRAY['parking', 'lift'], true, 'Near Infinity Mall'),
('f4444444-4444-4444-4444-444444444447', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'G-707', 3, 90000, 1700, 'E', 'Juhu', 'Juhu Tara Road, Mumbai', ARRAY['parking', 'lift', 'security'], true, 'Close to Juhu Beach'),
('f4444444-4444-4444-4444-444444444448', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'H-808', 1, 40000, 600, 'S', 'Vile Parle East', 'Hanuman Road, Vile Parle East, Mumbai', ARRAY['lift', 'security'], true, 'Near domestic airport'),
('f4444444-4444-4444-4444-444444444449', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'I-909', 2, 70000, 1300, 'NW', 'Lower Parel', 'Phoenix Mills Area, Lower Parel, Mumbai', ARRAY['parking', 'lift', 'gym'], true, 'High-rise luxury living'),
('f4444444-4444-4444-4444-44444444444A', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'J-1101', 3, 95000, 1800, 'E', 'Khar West', 'S V Road, Khar West, Mumbai', ARRAY['parking', 'lift', 'security'], true, 'Premium neighborhood'),

('f4444444-4444-4444-4444-44444444444B', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'K-1202', 2, 52000, 1150, 'SE', 'Santacruz East', 'Kalina, Santacruz East, Mumbai', ARRAY['parking', 'lift'], true, 'Close to BKC'),
('f4444444-4444-4444-4444-44444444444C', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'L-1303', 1, 38000, 580, 'W', 'Chembur', 'Eastern Express Highway, Chembur, Mumbai', ARRAY['lift'], true, 'Great connectivity'),
('f4444444-4444-4444-4444-44444444444D', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'M-1404', 3, 88000, 1650, 'N', 'Colaba', 'Causeway Road, Colaba, Mumbai', ARRAY['parking', 'security'], true, 'Heritage area'),
('f4444444-4444-4444-4444-44444444444E', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'N-1505', 2, 65000, 1250, 'S', 'Sion', 'Ambedkar Road, Sion, Mumbai', ARRAY['parking', 'lift'], true, 'Central location'),
('f4444444-4444-4444-4444-44444444444F', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'O-1606', 4, 130000, 2400, 'W', 'Marine Drive', 'Queen’s Necklace, Marine Drive, Mumbai', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Sea-facing luxury'),

('f4444444-4444-4444-4444-444444444450', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'P-1707', 2, 60000, 1200, 'NE', 'Dadar West', 'Portuguese Church Road, Dadar West, Mumbai', ARRAY['parking', 'lift'], true, 'Heart of the city'),
('f4444444-4444-4444-4444-444444444451', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'Q-1808', 1, 30000, 520, 'E', 'Kurla West', 'LBS Road, Kurla West, Mumbai', ARRAY['lift'], true, 'Budget-friendly'),
('f4444444-4444-4444-4444-444444444452', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'R-1909', 3, 75000, 1500, 'NW', 'Ghatkopar East', 'Pant Nagar, Ghatkopar East', ARRAY['parking', 'lift', 'security'], true, 'Developed suburb'),
('f4444444-4444-4444-4444-444444444453', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'S-2001', 2, 50000, 1100, 'N', 'Mulund West', 'LBS Marg, Mulund West, Mumbai', ARRAY['parking', 'lift'], true, 'Calm & clean locality'),
('f4444444-4444-4444-4444-444444444454', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'T-2102', 4, 125000, 2300, 'W', 'Altamount Road', 'Peddar Road, Altamount, Mumbai', ARRAY['parking', 'lift', 'gym', 'pool'], true, 'Ultra-premium address'),

('f4444444-4444-4444-4444-444444444455', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'U-2203', 3, 82000, 1550, 'S', 'Matunga', 'King’s Circle Road, Matunga, Mumbai', ARRAY['parking', 'lift'], true, 'Cultural hub'),
('f4444444-4444-4444-4444-444444444456', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'V-2304', 2, 58000, 1150, 'E', 'Bhandup West', 'LBS Road, Bhandup West, Mumbai', ARRAY['parking'], true, 'Growing suburb'),
('f4444444-4444-4444-4444-444444444457', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'W-2405', 1, 32000, 540, 'W', 'Jogeshwari East', 'JVLR Road, Jogeshwari East', ARRAY['lift'], true, 'Good transport access'),
('f4444444-4444-4444-4444-444444444458', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'X-2506', 2, 65000, 1300, 'NE', 'Vikhroli West', 'Station Road, Vikhroli West, Mumbai', ARRAY['parking', 'lift', 'security'], true, 'Corporate hub nearby'),
('f4444444-4444-4444-4444-444444444459', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'Y-2607', 3, 90000, 1800, 'N', 'Chakala', 'Andheri-Kurla Road, Chakala, Mumbai', ARRAY['parking', 'lift'], true, 'Close to metro & airport'),

('f4444444-4444-4444-4444-44444444445A', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'Z-2708', 2, 70000, 1250, 'S', 'Churchgate', 'Marine Lines, Churchgate, Mumbai', ARRAY['parking', 'lift'], true, 'South Mumbai premium zone'),
('f4444444-4444-4444-4444-44444444445B', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'AA-2809', 1, 34000, 560, 'E', 'Kandivali East', 'Thakur Village, Kandivali East, Mumbai', ARRAY['lift'], true, 'Family-friendly locality'),
('f4444444-4444-4444-4444-44444444445C', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'BB-2901', 4, 135000, 2500, 'W', 'Walkeshwar', 'Malabar Hill, Walkeshwar, Mumbai', ARRAY['parking', 'lift', 'gym', 'security'], true, 'Super-luxury heritage zone'),
('f4444444-4444-4444-4444-44444444445D', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'CC-3002', 3, 92000, 1750, 'NW', 'Byculla', 'Rani Baug, Byculla, Mumbai', ARRAY['parking', 'lift'], true, 'Central Mumbai access'),
('f4444444-4444-4444-4444-44444444445E', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'DD-3103', 2, 58000, 1200, 'N', 'Mazgaon', 'Dockyard Road, Mazgaon, Mumbai', ARRAY['parking'], true, 'Harbour-line locality'),

('f4444444-4444-4444-4444-44444444445F', 'd0014c51-a601-4c2e-becf-34eb611874e2', 'EE-3204', 3, 105000, 1900, 'S', 'Nariman Point', 'NCPA Road, Nariman Point, Mumbai', ARRAY['parking', 'security'], true, 'Business district with sea view')
ON CONFLICT (id) DO NOTHING;


-- =========================================
-- 10. INSERT SUBSCRIPTION PLAN
-- =========================================

INSERT INTO subscription_plans (
  id, 
  name, 
  description, 
  price_monthly, 
  price_yearly, 
  max_flats, 
  max_tenants, 
  max_matches_per_month
) VALUES (
  '00000000-0000-0000-0000-000000000001',
  'Professional',
  'All-in-one plan for property agents',
  999,
  9999,
  100,
  100,
  1000
)
ON CONFLICT (id) DO NOTHING;

-- =========================================
-- 11. INSERT SUBSCRIPTIONS - CORRECTED UUIDs
-- =========================================

INSERT INTO subscriptions (
  id, agent_id, plan_id, status, billing_cycle,
  start_date, end_date, next_renewal_date,
  amount, flats_used, tenants_used
) VALUES
-- Agent 1 - Active monthly
('b1111111-1111-1111-1111-111111111111', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', '00000000-0000-0000-0000-000000000001', 'active', 'monthly',
 NOW() - INTERVAL '15 days', NOW() + INTERVAL '15 days', NOW() + INTERVAL '15 days', 999, 8, 5),

-- Agent 2 - Active yearly
('b2222222-2222-2222-2222-222222222222', '4c3084d6-42c6-418d-be32-bca8aa5a7593', '00000000-0000-0000-0000-000000000001', 'active', 'yearly',
 NOW() - INTERVAL '2 months', NOW() + INTERVAL '10 months', NOW() + INTERVAL '10 months', 9999, 6, 4),

-- Agent 3 - Active monthly
('b3333333-3333-3333-3333-333333333333', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', '00000000-0000-0000-0000-000000000001', 'active', 'monthly',
 NOW() - INTERVAL '10 days', NOW() + INTERVAL '20 days', NOW() + INTERVAL '20 days', 999, 5, 3),

-- Agent 4 - Expired
('b4444444-4444-4444-4444-444444444444', 'd0014c51-a601-4c2e-becf-34eb611874e2', '00000000-0000-0000-0000-000000000001', 'expired', 'monthly',
 NOW() - INTERVAL '2 months', NOW() - INTERVAL '5 days', NULL, 999, 5, 3)
ON CONFLICT (id) DO NOTHING;

-- =========================================
-- 12. INSERT PAYMENT HISTORY - CORRECTED UUIDs
-- =========================================

INSERT INTO payment_history (subscription_id, agent_id, amount, status, payment_method, transaction_id, paid_at) VALUES
('b1111111-1111-1111-1111-111111111111', 'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f', 999, 'succeeded', 'upi', 'pay_Abc123', NOW() - INTERVAL '15 days'),
('b2222222-2222-2222-2222-222222222222', '4c3084d6-42c6-418d-be32-bca8aa5a7593', 9999, 'succeeded', 'card', 'pay_Xyz789', NOW() - INTERVAL '2 months'),
('b3333333-3333-3333-3333-333333333333', 'b5d69aec-db9c-4c3e-997c-7e619e02dec7', 999, 'succeeded', 'upi', 'pay_Def456', NOW() - INTERVAL '10 days')
ON CONFLICT DO NOTHING;

-- =========================================
-- 13. VERIFY DATA INSERTED
-- =========================================

DO $$
DECLARE
  agent_count INT;
  flat_count INT;
  tenant_count INT;
  sub_count INT;
BEGIN
  SELECT COUNT(*) INTO agent_count FROM agents;
  SELECT COUNT(*) INTO flat_count FROM flats;
  SELECT COUNT(*) INTO tenant_count FROM tenants;
  SELECT COUNT(*) INTO sub_count FROM subscriptions;
  
  RAISE NOTICE 'Seeded % agents, % flats, % tenants, % subscriptions', 
    agent_count, flat_count, tenant_count, sub_count;
END $$;

-- =========================================
-- 4. VERIFICATION QUERY
-- =========================================

-- Check users created with agent_id in metadata
SELECT 
  u.email,
  u.raw_app_meta_data->>'agent_id' as agent_id,
  u.raw_app_meta_data->>'role' as role,
  a.name as agent_name
FROM auth.users u
LEFT JOIN agents a ON a.id = (u.raw_app_meta_data->>'agent_id')::uuid
WHERE u.email LIKE '%@%.com';

-- =========================================
-- 2. INSERT Tenants FOR ALL AGENTS
-- =========================================

INSERT INTO tenants (
  id, agent_id, name, phone, occupation, bhk_type,
  budget_min, budget_max, sft_min, facing,
  preferred_locations, move_in_date, family_size,
  pet_friendly, notes, metadata
)
VALUES

----------------------------------------------------------------------
-- 🔵 AGENT 1 — Pune (30 Tenants)
----------------------------------------------------------------------

(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Rohan Mehta','+919876543210','Software Engineer',2,20000,30000,800,'N',ARRAY['Hinjewadi','Baner'],'2025-12-01',2,true,'Looking for modern amenities','{"preferred_floor":"3rd"}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Priya Sharma','+919812345678','Teacher',1,12000,18000,500,'E',ARRAY['Wakad','Kothrud'],'2025-11-20',1,false,'Near schools preferred','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Amit Kulkarni','+919889900112','Data Analyst',2,22000,32000,850,'W',ARRAY['Baner','Balewadi'],'2025-12-10',2,false,'Prefers semi-furnished','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Neha Joshi','+918887665544','Doctor',2,30000,45000,900,'S',ARRAY['Aundh','Pashan'],'2025-11-30',3,true,'Covered parking required','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Karan Deshmukh','+919887654321','Mechanical Engineer',1,15000,22000,600,'N',ARRAY['Hinjewadi Phase-2'],'2025-12-05',1,false,'Close to office','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Ritika Salve','+919900112233','Architect',2,26000,35000,750,'E',ARRAY['Baner','Balewadi'],'2025-12-18',2,false,'New building preferred','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Vishal Khare','+919955443322','Sales Manager',3,30000,50000,1100,'W',ARRAY['Aundh'],'2025-12-22',4,false,'Requires 2 car park','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Minal Pathak','+918822334455','HR Manager',2,24000,33000,850,'N',ARRAY['Wakad'],'2025-11-28',2,false,'Furnished preferred','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Sameer Lokhande','+918877665511','Developer',1,18000,25000,700,'E',ARRAY['Baner'],'2025-12-02',1,true,'Pet-friendly','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Aishwarya Gokhale','+918811223344','Nurse',1,10000,15000,400,'S',ARRAY['Pashan'],'2025-11-25',1,false,'Quiet area needed','{}'),

(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Shivam Jain','+919900554433','Banker',2,27000,36000,900,'N',ARRAY['Balewadi'],'2025-12-10',3,false,'Modern kitchen','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Rutuja Kale','+918899221133','Lawyer',2,32000,42000,950,'W',ARRAY['Aundh','Kothrud'],'2025-11-22',2,false,'Prefers gated community','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Prathamesh Kulkarni','+919811233445','Trader',1,14000,20000,500,'W',ARRAY['Pimple Saudagar'],'2025-11-29',2,true,'Pet friendly required','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Gayatri Bhosale','+919887766554','Content Writer',1,13000,18000,450,'E',ARRAY['Wakad'],'2025-12-08',1,false,'Close to cafes','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Rohit Pawar','+919900443322','Event Manager',2,23000,30000,800,'S',ARRAY['Baner'],'2025-12-14',2,false,'Parking needed','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Sanjana More','+918822113355','Fashion Designer',2,28000,38000,900,'N',ARRAY['Aundh'],'2025-11-21',1,true,'Bright interiors','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Yash Gadkari','+918877663322','QA Engineer',1,16000,23000,600,'E',ARRAY['Hinjewadi'],'2025-11-30',1,false,'Must be new building','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Pooja Deokar','+919811223399','Admin',1,12000,17000,450,'N',ARRAY['Wakad'],'2025-12-11',2,false,'Budget strict','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Harshal Naik','+919955332211','Operations Manager',3,32000,50000,1100,'W',ARRAY['Kothrud'],'2025-12-20',4,true,'Needs garden area','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Snehal Shewale','+919800112244','Business Analyst',2,26000,34000,850,'S',ARRAY['Baner'],'2025-11-27',2,false,'Co-living okay','{}'),

(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Kunal Rane','+919911224455','Fitness Trainer',1,15000,22000,600,'N',ARRAY['Aundh'],'2025-12-09',1,false,'Gym nearby','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Deepa Kamat','+918899332211','Counsellor',2,20000,28000,800,'E',ARRAY['Pashan'],'2025-12-01',2,false,'Quiet locality','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Sameer Bendre','+919844556677','Startup Founder',2,35000,50000,900,'W',ARRAY['Baner'],'2025-12-12',2,true,'High-speed internet must','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Pallavi Dixit','+919866778899','Nurse',1,10000,15000,400,'N',ARRAY['Wakad'],'2025-12-18',1,false,'Budget friendly only','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Viraj Kelkar','+919811009988','IT Support',1,17000,23000,600,'S',ARRAY['Hinjewadi'],'2025-11-26',1,true,'Pet allowed needed','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Mrunal Inamdar','+918899554433','Professor',2,28000,38000,900,'E',ARRAY['Aundh'],'2025-11-29',3,false,'Prefer near colleges','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Nikhil Dalvi','+919887766443','Bank Manager',3,35000,52000,1200,'N',ARRAY['Kothrud'],'2025-12-14',4,false,'Spacious balcony','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Ashwini Sathe','+919811224466','Dentist',2,25000,33000,800,'W',ARRAY['Pashan'],'2025-11-30',2,false,'Covered parking needed','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Ajay Mahajan','+919877665500','Hotel Manager',1,18000,25000,650,'E',ARRAY['Baner'],'2025-12-03',1,false,'Flexible move-in','{}'),
(uuid_generate_v4(),'b5d69aec-db9c-4c3e-997c-7e619e02dec7','Rashmi Apte','+919900221133','Journalist',1,14000,20000,500,'S',ARRAY['Aundh'],'2025-11-26',1,true,'Must allow pets','{}'),

----------------------------------------------------------------------
-- 🟢 AGENT 2 — Mumbai (30 Tenants)
----------------------------------------------------------------------

(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Sonal Desai','+918765432109','Accountant',2,30000,40000,1000,'E',ARRAY['Andheri West','Bandra West'],'2025-11-25',2,false,'Close to office','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Rahul Verma','+919812334455','Designer',1,25000,32000,600,'S',ARRAY['Powai','Vikhroli'],'2025-12-15',1,true,'Pet friendly preferred','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Tanvi Sheth','+919900221199','Software Engineer',2,35000,48000,900,'N',ARRAY['Andheri East','Powai'],'2025-12-01',2,false,'Prefer furnished','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Jay Karia','+918800992233','Finance Analyst',1,28000,35000,650,'W',ARRAY['Goregaon East'],'2025-12-10',1,false,'Close to metro','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Mira Nambiar','+919887665599','Doctor',2,42000,60000,1000,'E',ARRAY['Bandra West','Juhu'],'2025-12-20',3,false,'Quiet locality','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Arjun Malhotra','+918977112233','Actor',1,40000,55000,600,'S',ARRAY['Versova'],'2025-12-05',1,true,'Bright interior needed','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Roshni Vora','+919812556677','Journalist',1,30000,38000,550,'N',ARRAY['Dadar'],'2025-11-28',1,false,'Close to office','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Nikhil Shah','+918899331122','Chartered Accountant',2,38000,52000,950,'W',ARRAY['Matunga West'],'2025-11-30',3,false,'Parking required','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Surbhi Jain','+919833665544','Teacher',1,20000,28000,500,'E',ARRAY['Sion'],'2025-11-26',2,false,'Budget strict','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Himanshu Trivedi','+919811223300','Bank Manager',2,45000,60000,1100,'N',ARRAY['Chembur'],'2025-12-14',3,true,'Pet friendly','{}'),

(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Ankita Rao','+918899221144','Nutritionist',1,25000,33000,600,'N',ARRAY['Vile Parle East'],'2025-11-27',1,false,'New building preferred','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Sahil Kapadia','+919955442233','Photographer',1,23000,30000,550,'E',ARRAY['Andheri West'],'2025-12-03',1,true,'Balcony must','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Rhea Mascarenhas','+919811007755','PR Manager',2,35000,47000,900,'W',ARRAY['Bandra East'],'2025-12-12',2,false,'Gated society','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Chetan Bhatt','+918800223344','Software Tester',1,27000,35000,650,'S',ARRAY['Goregaon West'],'2025-12-17',2,false,'Near mall','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Devika Menon','+919833221177','Lawyer',2,38000,52000,1000,'N',ARRAY['Matunga'],'2025-12-09',3,false,'Parking required','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Aman Kukreja','+919844556600','Trader',1,26000,34000,700,'W',ARRAY['Powai'],'2025-12-06',1,false,'Semi-furnished okay','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Ishita Gada','+918877665522','Researcher',1,22000,30000,550,'E',ARRAY['Sion'],'2025-12-10',1,false,'Quiet lane preferred','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Rohan Makhija','+919900112288','Investment Banker',2,50000,75000,1200,'N',ARRAY['Bandra West'],'2025-12-18',3,true,'High-end building','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Lavanya Gokhale','+919800223344','Dentist',2,38000,50000,900,'E',ARRAY['Vile Parle West'],'2025-11-21',2,false,'Parking needed','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Suresh Gupta','+918899554477','Professor',2,30000,42000,850,'S',ARRAY['Andheri East'],'2025-11-30',3,false,'Near college','{}'),

(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Pooja Keni','+919833441122','Clinical Researcher',1,24000,31000,600,'W',ARRAY['Chembur'],'2025-12-05',1,false,'Quiet building','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Rajat Choksi','+919977665511','Operations Lead',2,42000,55000,950,'E',ARRAY['Goregaon East'],'2025-12-02',3,false,'Close to metro','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Nidhi Jethwa','+918899003311','Content Writer',1,20000,26000,500,'N',ARRAY['Andheri East'],'2025-11-29',1,false,'Budget tight','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Farhan Merchant','+919822334411','Logistics Manager',2,35000,45000,850,'W',ARRAY['Kurla'],'2025-12-07',2,false,'Parking needed','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Serena Dsilva','+918800556699','Nurse',1,18000,24000,450,'S',ARRAY['Sion'],'2025-11-26',1,false,'Near hospital','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Kushal Vaid','+919955003344','Startup Founder',2,45000,65000,1000,'N',ARRAY['Bandra'],'2025-12-17',2,true,'High-speed internet','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Meghna Pillai','+919811224422','Fashion Designer',2,30000,42000,850,'E',ARRAY['Juhu'],'2025-12-11',2,false,'Furnished needed','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Tejas Deshpande','+919977661122','Event Manager',1,25000,33000,550,'W',ARRAY['Andheri West'],'2025-12-03',1,false,'Late-night access','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Kinjal Patel','+919800441177','Graphic Designer',1,23000,31000,600,'N',ARRAY['Goregaon'],'2025-12-19',1,true,'Pet friendly','{}'),
(uuid_generate_v4(),'4c3084d6-42c6-418d-be32-bca8aa5a7593','Harsh Goenka','+919811664422','Marketing Lead',3,60000,85000,1400,'E',ARRAY['Bandra West'],'2025-12-20',4,false,'Luxury property','{}'),

----------------------------------------------------------------------
-- 🔴 AGENT 3 — Navi Mumbai + South Mumbai (30 Tenants)
----------------------------------------------------------------------

(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Aditya Patil','+919877665544','Engineer',2,35000,45000,1000,'N',ARRAY['Worli','Lower Parel'],'2025-12-12',2,false,'Close to offices','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Sneha Iyer','+919900556677','Designer',1,28000,35000,600,'E',ARRAY['Bandra','Khar'],'2025-12-08',1,true,'Furnished apartment','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Rohan Shetty','+918899221100','Lawyer',2,60000,80000,1100,'W',ARRAY['Worli'],'2025-12-05',3,false,'Covered parking needed','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Ayesha Merchant','+919844553322','Doctor',2,55000,75000,1000,'N',ARRAY['Lower Parel'],'2025-12-10',2,false,'High floor','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Samir D’Souza','+919822334455','Actor',1,70000,95000,700,'E',ARRAY['Bandra West'],'2025-12-20',1,true,'Sea view if possible','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Karishma Gokhale','+919811228877','Marketing Director',3,90000,120000,1500,'W',ARRAY['Pedder Road'],'2025-12-22',4,false,'Luxury only','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Veer Jain','+919811099443','Investment Banker',2,85000,120000,1300,'N',ARRAY['Worli'],'2025-12-14',2,false,'Near office','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Naina Parekh','+918877664411','Fashion Buyer',1,55000,75000,650,'S',ARRAY['Bandra'],'2025-12-11',1,true,'Bright interiors','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Rishi Menda','+919811223344','Consultant',2,70000,90000,1100,'E',ARRAY['Lower Parel'],'2025-12-05',3,false,'Quiet building','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Aparna Sawant','+918899112266','HR Lead',2,60000,80000,1000,'W',ARRAY['Mahim'],'2025-12-09',2,false,'Near schools','{}'),

(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Yash Bhatia','+919977665522','Founder',1,70000,100000,700,'N',ARRAY['Worli'],'2025-12-18',1,true,'Pet friendly','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Smriti Nair','+918800221199','Psychologist',2,50000,70000,950,'S',ARRAY['Bandra West'],'2025-11-29',3,false,'Quiet locality','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Siddharth Chawla','+919900332244','Banker',2,65000,90000,1100,'E',ARRAY['Prabhadevi'],'2025-12-02',3,false,'Sea view preferred','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Meera Arora','+919844221133','Architect',2,60000,80000,1000,'W',ARRAY['Dadar'],'2025-12-07',2,false,'Modern building','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Ankit Lodha','+919822998877','Equity Trader',1,65000,90000,700,'N',ARRAY['Worli'],'2025-12-12',1,false,'Higher floor','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Mahima Balan','+918800552233','Interior Designer',1,55000,75000,650,'W',ARRAY['Khar'],'2025-11-30',1,true,'Furnished only','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Sarthak Shah','+918877665577','Corporate Lawyer',3,90000,130000,1500,'N',ARRAY['Worli'],'2025-12-20',4,false,'Premium property','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Divya Poojary','+919811557744','Dentist',2,55000,75000,950,'S',ARRAY['Mahim'],'2025-12-16',2,false,'Near clinic','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Krish Singhania','+918800113311','Entrepreneur',2,80000,110000,1200,'W',ARRAY['Prabhadevi'],'2025-12-10',3,true,'Private parking','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Shreya Vadgama','+919800224400','Research Analyst',1,45000,60000,600,'E',ARRAY['Lower Parel'],'2025-11-28',1,false,'Quiet building','{}'),

(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Aarav Bhagat','+919977554422','Hotel Manager',1,48000,65000,650,'N',ARRAY['Worli'],'2025-12-18',2,false,'Close to station','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Natasha Kohli','+918899665544','Digital Strategist',2,60000,85000,1000,'E',ARRAY['Bandra'],'2025-12-05',2,true,'Pet friendly','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Rudra Shukla','+919977334455','Banking Analyst',2,55000,76000,950,'W',ARRAY['Lower Parel'],'2025-12-02',3,false,'Gated society','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Neelam Poojari','+918811224466','Nurse',1,35000,50000,600,'S',ARRAY['Mahim'],'2025-12-11',1,false,'Near hospital','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Jonathan Irani','+919833220099','Sales Lead',2,60000,80000,1000,'E',ARRAY['Dadar'],'2025-12-19',2,false,'New building preferred','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Pia Hazare','+918822334477','Fashion Stylist',1,48000,62000,650,'N',ARRAY['Bandra West'],'2025-12-22',1,true,'Furnished preferred','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Abhay Khanna','+919900221166','Actor',1,75000,100000,700,'W',ARRAY['Juhu'],'2025-12-08',1,true,'Sea view','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Mehek Luthra','+919811003311','Chef',1,40000,58000,650,'S',ARRAY['Worli'],'2025-12-04',1,false,'Near restaurant district','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Zaid Contractor','+918890221100','Business Consultant',2,70000,90000,1000,'N',ARRAY['Lower Parel'],'2025-12-14',3,false,'High-speed internet','{}'),
(uuid_generate_v4(),'ac38ccf0-2509-4a4d-ab6e-9ddba438c64f','Ritika Khurana','+919844556699','Artist',1,38000,52000,600,'E',ARRAY['Bandra'],'2025-12-06',1,true,'Bright studio-like home','{}')

----------------------------------------------------------------------
-- END OF VALUES
----------------------------------------------------------------------

ON CONFLICT (id) DO NOTHING;
