INSERT INTO supply_items (id, type, name, totalDose, usedDose, dosePerUnit, molecule, administrationRoute, dosingBasis) VALUES (990001, 'medication', 'Example pen', '15', '2.4', '0.05', '{"name":"tirzepatide","massUnit":"mg"}', 'injection', 'mass');
INSERT INTO supply_items (id, type, name, totalDose, usedDose, dosePerUnit, molecule, administrationRoute, dosingBasis) VALUES (990002, 'medication', 'Example nasal spray', '10', '0', '0.1', '{"name":"tirzepatide","massUnit":"mg"}', 'intranasal', 'mass');
INSERT INTO supply_items (id, type, name, totalDose, usedDose, dosePerUnit, molecule, administrationRoute, dosingBasis) VALUES (990003, 'medication', 'Example powder', '10', '0', '1', '{"name":"tirzepatide","massUnit":"mg"}', 'other', 'mass');
INSERT INTO nikki_vials (id, supplyItemId, stage, parts, startStrength, openedOn, pen) VALUES (990001, 990001, 'inUse', '[]', '1/20', '2026-12-20T00:00:00.000Z', 'clicks');
INSERT INTO nikki_vials (id, supplyItemId, stage, parts, startStrength, sprayVolume) VALUES (990002, 990002, 'reserve', '[]', '1/10', '1/10');
INSERT INTO nikki_vials (id, supplyItemId, stage, parts, startStrength) VALUES (990003, 990003, 'reserve', '[]', '1');
