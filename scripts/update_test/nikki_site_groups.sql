INSERT INTO nikki_site_groups (id, name, sites) VALUES (950001, 'Subcutaneous', '[{"preset":"leftAbdomen","kind":"preset"},{"preset":"rightAbdomen","kind":"preset"},{"label":"Lower back","kind":"custom"}]');
INSERT INTO nikki_site_groups (id, name, sites) VALUES (950002, 'Legs', '[{"preset":"leftThigh","kind":"preset"},{"preset":"rightThigh","kind":"preset"}]');
UPDATE nikki_schedule_states SET siteGroup = 950002 WHERE id = 25;
