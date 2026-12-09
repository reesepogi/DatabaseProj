USE RoboticsLabDB;
GO

/* UPDATE OPERATIONS */

-- U1. Update ONE field of ONE record: the lab manager approves booking 14
SELECT BookingID, Status FROM dbo.Bookings WHERE BookingID = 14;   -- before: Pending

UPDATE dbo.Bookings
SET    Status = 'Approved'
WHERE  BookingID = 14;

SELECT BookingID, Status FROM dbo.Bookings WHERE BookingID = 14;   -- after: Approved
GO

-- U2. Update SEVERAL fields at once: the YuMi repair is finished
SELECT LogID, EquipmentID, ResolvedAt, RepairCost FROM dbo.MaintenanceLogs WHERE LogID = 1;

UPDATE dbo.MaintenanceLogs
SET    ResolvedAt = SYSDATETIME(),
       RepairCost = 430.00
WHERE  LogID = 1;

SELECT LogID, EquipmentID, ResolvedAt, RepairCost FROM dbo.MaintenanceLogs WHERE LogID = 1;
GO

/* U3. Update with a SUBQUERY: put back into service every item that is in
   'Maintenance' but has no open repair any more.
   This fires trigger trg_Equipment_StatusAudit -> row in EquipmentStatusHistory. */
SELECT EquipmentID, Name, Status FROM dbo.Equipment WHERE Status = 'Maintenance';

UPDATE dbo.Equipment
SET    Status = 'Available'
WHERE  Status = 'Maintenance'
  AND  NOT EXISTS (SELECT 1 FROM dbo.MaintenanceLogs m
                   WHERE  m.EquipmentID = Equipment.EquipmentID
                     AND  m.ResolvedAt IS NULL);

SELECT EquipmentID, Name, Status FROM dbo.Equipment WHERE EquipmentID = 4;
SELECT * FROM dbo.EquipmentStatusHistory;          -- written automatically by the trigger
GO

/* U4. Update with a CALCULATION and a JOIN: robot arms get 10 % more expensive per hour.
   Existing bookings keep their old rate (BookingItems.HourlyRate is a snapshot). */
SELECT e.EquipmentID, e.Name, t.Name AS Type, e.HourlyRate
FROM   dbo.Equipment e JOIN dbo.EquipmentTypes t ON t.TypeID = e.TypeID
WHERE  t.Name IN (N'Industrial Robot', N'Collaborative Robot');

UPDATE e
SET    e.HourlyRate = ROUND(e.HourlyRate * 1.10, 2)
FROM   dbo.Equipment      AS e
JOIN   dbo.EquipmentTypes AS t ON t.TypeID = e.TypeID
WHERE  t.Name IN (N'Industrial Robot', N'Collaborative Robot');

SELECT e.EquipmentID, e.Name, t.Name AS Type, e.HourlyRate
FROM   dbo.Equipment e JOIN dbo.EquipmentTypes t ON t.TypeID = e.TypeID
WHERE  t.Name IN (N'Industrial Robot', N'Collaborative Robot');
GO

/* U5. Update a booking line: the LiDAR is needed for 2 hours instead of 3.
   Trigger trg_BookingItems_RecalcCost recalculates Bookings.TotalCost. */
SELECT BookingID, TotalCost FROM dbo.Bookings WHERE BookingID = 15;   -- before: 42.00

UPDATE dbo.BookingItems
SET    Hours = 2
WHERE  BookingID = 15 AND EquipmentID = 9;

SELECT BookingID, TotalCost FROM dbo.Bookings WHERE BookingID = 15;   -- after: 34.00
GO

/* DELETE OPERATIONS (conditional) */

/* D1. Delete cancelled bookings.
   FK_BookingItems_Bookings has ON DELETE CASCADE -> its items are deleted too. */
SELECT b.BookingID, b.Status, COUNT(bi.BookingItemID) AS Items
FROM   dbo.Bookings b LEFT JOIN dbo.BookingItems bi ON bi.BookingID = b.BookingID
WHERE  b.Status = 'Cancelled'
GROUP BY b.BookingID, b.Status;

DELETE FROM dbo.Bookings
WHERE  Status = 'Cancelled';

SELECT COUNT(*) AS ItemsLeftForBooking5 FROM dbo.BookingItems WHERE BookingID = 5;   -- 0 -> cascaded
GO

-- D2. Delete with a COMBINED condition: low-severity logs resolved before 2026
SELECT LogID, EquipmentID, Severity, ResolvedAt
FROM   dbo.MaintenanceLogs
WHERE  Severity = 1 AND ResolvedAt < '2026-01-01';

DELETE FROM dbo.MaintenanceLogs
WHERE  Severity = 1
  AND  ResolvedAt < '2026-01-01';

SELECT COUNT(*) AS LogsLeft FROM dbo.MaintenanceLogs;
GO

/* D3. Delete with a subquery (NOT EXISTS): remove retired equipment that was never booked.
   Its maintenance logs are removed by ON DELETE CASCADE. */
SELECT e.EquipmentID, e.Name, e.Status
FROM   dbo.Equipment e
WHERE  e.Status = 'Retired'
  AND  NOT EXISTS (SELECT 1 FROM dbo.BookingItems bi WHERE bi.EquipmentID = e.EquipmentID);

DELETE e
FROM   dbo.Equipment AS e
WHERE  e.Status = 'Retired'
  AND  NOT EXISTS (SELECT 1 FROM dbo.BookingItems bi WHERE bi.EquipmentID = e.EquipmentID);

SELECT COUNT(*) AS LogsOfDeletedDrone FROM dbo.MaintenanceLogs WHERE EquipmentID = 15;  -- 0
GO

/* FULL TABLE TRUNCATION
   TRUNCATE removes ALL rows at once, is minimally logged (fast),
   resets the IDENTITY counter, has no WHERE and does not fire triggers.
   It is NOT allowed on a table that is referenced by a FOREIGN KEY. */

-- T1. Clear the status-change log
SELECT COUNT(*) AS RowsBefore FROM dbo.EquipmentStatusHistory;

TRUNCATE TABLE dbo.EquipmentStatusHistory;

SELECT COUNT(*) AS RowsAfter FROM dbo.EquipmentStatusHistory;             -- 0
SELECT IDENT_CURRENT('dbo.EquipmentStatusHistory') AS IdentityAfterTruncate;  -- reset to seed
GO

-- T2. (Demonstration only — uncomment to see the error)
-- TRUNCATE TABLE dbo.EquipmentTypes;
-- Msg 4712: Cannot truncate table 'dbo.EquipmentTypes' because it is being
--           referenced by a FOREIGN KEY constraint.
-- For such tables use DELETE (after removing the child rows).
