INSERT INTO nikki_batches (id, name, boughtOn, note) VALUES (980001, 'Example pack', '2026-12-01T00:00:00.000Z', 'Example note');
UPDATE nikki_vials SET batchId = 980001, discardOn = '2027-01-06T00:00:00.000Z' WHERE id = 54;
UPDATE nikki_mixing_liquids SET batchId = 980001, expiresOn = '2028-03-31T00:00:00.000Z' WHERE id = 970001;
