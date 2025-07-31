-- Insert sample properties for Montreal area (for development/testing)
INSERT INTO properties (
    source, external_id, type, status, address, city, province, postal_code,
    location, latitude, longitude, price, price_label, size, size_unit,
    description, description_fr, features, images, listing_date
) VALUES
-- Available properties
(
    'duproprio', 'dp001', 'land', 'available',
    '123 Rue Saint-Laurent, Montréal', 'Montréal', 'QC', 'H2X 2T1',
    ST_SetSRID(ST_MakePoint(-73.5935, 45.5217), 4326), 45.5217, -73.5935,
    150000.00, '$150,000', 5000, 'sqft',
    'Beautiful lot in downtown Montreal with city views',
    'Magnifique terrain au centre-ville de Montréal avec vue sur la ville',
    ARRAY['city_view', 'utilities_available', 'corner_lot'],
    ARRAY['https://example.com/image1.jpg', 'https://example.com/image2.jpg'],
    NOW() - INTERVAL '5 days'
),
(
    'centris', 'c001', 'house', 'available',
    '456 Avenue du Parc, Montréal', 'Montréal', 'QC', 'H2W 2M8',
    ST_SetSRID(ST_MakePoint(-73.5851, 45.5238), 4326), 45.5238, -73.5851,
    850000.00, '$850,000', 2500, 'sqft',
    'Charming Victorian house with modern renovations',
    'Charmante maison victorienne avec rénovations modernes',
    ARRAY['renovated', 'historical', 'garage', 'garden'],
    ARRAY['https://example.com/house1.jpg'],
    NOW() - INTERVAL '3 days'
),
(
    'duproprio', 'dp002', 'land', 'available',
    '789 Chemin de la Rivière, Laval', 'Laval', 'QC', 'H7A 1A1',
    ST_SetSRID(ST_MakePoint(-73.6905, 45.5731), 4326), 45.5731, -73.6905,
    95000.00, '$95,000', 15000, 'sqft',
    'Large lot near water with mature trees',
    'Grand terrain près de l\'eau avec arbres matures',
    ARRAY['waterfront', 'mature_trees', 'large_lot'],
    ARRAY['https://example.com/lot1.jpg'],
    NOW() - INTERVAL '1 day'
),
-- Sold properties
(
    'centris', 'c002', 'condo', 'sold',
    '321 Rue Sherbrooke Est, Montréal', 'Montréal', 'QC', 'H2L 1L3',
    ST_SetSRID(ST_MakePoint(-73.5586, 45.5200), 4326), 45.5200, -73.5586,
    450000.00, '$450,000', 1200, 'sqft',
    'Modern condo with great amenities',
    'Condo moderne avec d\'excellentes commodités',
    ARRAY['modern', 'amenities', 'balcony'],
    ARRAY['https://example.com/condo1.jpg'],
    NOW() - INTERVAL '10 days'
),
-- Pending properties
(
    'duproprio', 'dp003', 'house', 'pending',
    '654 Boulevard Saint-Joseph, Montréal', 'Montréal', 'QC', 'H2J 1L5',
    ST_SetSRID(ST_MakePoint(-73.5756, 45.5267), 4326), 45.5267, -73.5756,
    720000.00, '$720,000', 2000, 'sqft',
    'Family home in quiet neighborhood',
    'Maison familiale dans un quartier tranquille',
    ARRAY['family_friendly', 'quiet', 'schools_nearby'],
    ARRAY['https://example.com/family1.jpg'],
    NOW() - INTERVAL '2 days'
),
-- More properties around Montreal area
(
    'centris', 'c003', 'land', 'available',
    '987 Route 132, Longueuil', 'Longueuil', 'QC', 'J4K 5A7',
    ST_SetSRID(ST_MakePoint(-73.5103, 45.5375), 4326), 45.5375, -73.5103,
    75000.00, '$75,000', 8000, 'sqft',
    'Affordable lot with development potential',
    'Terrain abordable avec potentiel de développement',
    ARRAY['development_potential', 'affordable', 'residential_zoning'],
    ARRAY['https://example.com/dev1.jpg'],
    NOW() - INTERVAL '7 days'
),
(
    'duproprio', 'dp004', 'commercial', 'available',
    '111 Rue Saint-Denis, Montréal', 'Montréal', 'QC', 'H2X 3K8',
    ST_SetSRID(ST_MakePoint(-73.5589, 45.5158), 4326), 45.5158, -73.5589,
    1200000.00, '$1,200,000', 4000, 'sqft',
    'Prime commercial space in busy area',
    'Espace commercial de premier choix dans un secteur achalandé',
    ARRAY['commercial', 'high_traffic', 'prime_location'],
    ARRAY['https://example.com/commercial1.jpg'],
    NOW() - INTERVAL '12 days'
),
(
    'centris', 'c004', 'house', 'available',
    '555 Avenue Papineau, Montréal', 'Montréal', 'QC', 'H2K 4J5',
    ST_SetSRID(ST_MakePoint(-73.5516, 45.5289), 4326), 45.5289, -73.5516,
    650000.00, '$650,000', 1800, 'sqft',
    'Recently renovated duplex with rental income',
    'Duplex récemment rénové avec revenus locatifs',
    ARRAY['duplex', 'rental_income', 'renovated', 'investment'],
    ARRAY['https://example.com/duplex1.jpg'],
    NOW() - INTERVAL '4 days'
);

-- Insert sample environmental data
INSERT INTO environmental_data (
    location, latitude, longitude, flood_risk, fire_risk, air_quality, noise_level, soil_quality
) VALUES
(ST_SetSRID(ST_MakePoint(-73.5935, 45.5217), 4326), 45.5217, -73.5935, 'low', 'low', 75.5, 65.2, 'good'),
(ST_SetSRID(ST_MakePoint(-73.5851, 45.5238), 4326), 45.5238, -73.5851, 'low', 'low', 72.8, 58.9, 'good'),
(ST_SetSRID(ST_MakePoint(-73.6905, 45.5731), 4326), 45.5731, -73.6905, 'medium', 'low', 82.1, 45.3, 'excellent'),
(ST_SetSRID(ST_MakePoint(-73.5586, 45.5200), 4326), 45.5200, -73.5586, 'low', 'low', 68.9, 72.4, 'fair'),
(ST_SetSRID(ST_MakePoint(-73.5756, 45.5267), 4326), 45.5267, -73.5756, 'low', 'low', 79.3, 52.1, 'good');

-- Create a test user
INSERT INTO users (
    email, hashed_password, first_name, last_name, language, preferences
) VALUES (
    'test@compozit.ca',
    '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', -- password = "password"
    'Test',
    'User',
    'en',
    '{"currency": "CAD", "units": "metric", "map_style": "streets", "notify_new_listings": true}'
);