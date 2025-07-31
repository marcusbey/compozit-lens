-- Remove sample data
DELETE FROM environmental_data WHERE latitude BETWEEN 45.5 AND 45.6 AND longitude BETWEEN -73.7 AND -73.5;
DELETE FROM properties WHERE source IN ('duproprio', 'centris') AND external_id LIKE 'dp%' OR external_id LIKE 'c%';
DELETE FROM users WHERE email = 'test@compozit.ca';