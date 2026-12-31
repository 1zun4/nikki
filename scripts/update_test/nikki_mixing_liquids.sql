INSERT INTO nikki_mixing_liquids (id, volume, brand, lot, openedOn, discardOn) VALUES (970001, '30', 'Example water', 'BW-17', '2026-12-10T00:00:00.000Z', '2027-01-07T00:00:00.000Z');
UPDATE nikki_mixing_liquids SET batchId = 980001, expiresOn = '2028-03-31T00:00:00.000Z' WHERE id = 970001;
