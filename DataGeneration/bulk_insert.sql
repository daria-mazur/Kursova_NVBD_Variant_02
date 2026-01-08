USE Rooms;
GO

-- очищення таблиць (порядок важливий через FK)
DELETE FROM Payments;
DELETE FROM Bills;
DELETE FROM Pacts;
DELETE FROM Tenants;
DELETE FROM Rooms;
DELETE FROM RoomTypes;
GO


-- KEEPIDENTITY, щоб зберегти ID, згенеровані
-- Це гарантує, що ключі в Bills і Payments співпадуть з Pacts.

PRINT 'Loading RoomTypes...';
BULK INSERT RoomTypes
FROM 'C:\Users\daria\Desktop\Kursova_NVBD_Variant_02\DataGeneration\data_output\RoomTypes.csv'
WITH (FIELDTERMINATOR = ',', ROWTERMINATOR = '\n', KEEPIDENTITY, CODEPAGE = '65001');

PRINT 'Loading Rooms...';
BULK INSERT Rooms
FROM 'C:\Users\daria\Desktop\Kursova_NVBD_Variant_02\DataGeneration\data_output\Rooms.csv'
WITH (FIELDTERMINATOR = ',', ROWTERMINATOR = '\n', KEEPIDENTITY, CODEPAGE = '65001');

PRINT 'Loading Tenants...';
BULK INSERT Tenants
FROM 'C:\Users\daria\Desktop\Kursova_NVBD_Variant_02\DataGeneration\data_output\Tenants.csv'
WITH (FIELDTERMINATOR = ',', ROWTERMINATOR = '\n', KEEPIDENTITY, CODEPAGE = '65001');

PRINT 'Loading Pacts...';
BULK INSERT Pacts
FROM 'C:\Users\daria\Desktop\Kursova_NVBD_Variant_02\DataGeneration\data_output\Pacts.csv'
WITH (FIELDTERMINATOR = ',', ROWTERMINATOR = '\n', KEEPIDENTITY, CODEPAGE = '65001');

PRINT 'Loading Bills...';
BULK INSERT Bills
FROM 'C:\Users\daria\Desktop\Kursova_NVBD_Variant_02\DataGeneration\data_output\Bills.csv'
WITH (FIELDTERMINATOR = ',', ROWTERMINATOR = '\n', KEEPIDENTITY, CODEPAGE = '65001');

PRINT 'Loading Payments...';
BULK INSERT Payments
FROM 'C:\Users\daria\Desktop\Kursova_NVBD_Variant_02\DataGeneration\data_output\Payments.csv'
WITH (FIELDTERMINATOR = ',', ROWTERMINATOR = '\n', KEEPIDENTITY, CODEPAGE = '65001');
GO

-- Перевірка результатів
SELECT 'Rooms' as TableName, COUNT(*) as Cnt FROM Rooms
UNION ALL
SELECT 'Tenants', COUNT(*) FROM Tenants
UNION ALL
SELECT 'Pacts (Expected > 100k)', COUNT(*) FROM Pacts
UNION ALL
SELECT 'Bills + Payments (Expected > 500k)', (SELECT COUNT(*) FROM Bills) + (SELECT COUNT(*) FROM Payments);
GO