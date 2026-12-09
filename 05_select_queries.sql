USE RoboticsLabDB;
GO

/* Q1. Lab inventory per equipment type
   Aggregates: COUNT, AVG, MIN, MAX, SUM
   GROUP BY one column, ORDER BY DESC then ASC */
SELECT  t.Name                                   AS EquipmentType,
        COUNT(e.EquipmentID)                     AS Items,
        CAST(AVG(e.HourlyRate) AS DECIMAL(6,2))  AS AvgHourlyRate,
        MIN(e.PurchasePrice)                     AS CheapestItem,
        MAX(e.PurchasePrice)                     AS MostExpensiveItem,
        SUM(e.PurchasePrice)                     AS TotalValue
FROM    dbo.EquipmentTypes AS t
JOIN    dbo.Equipment      AS e ON e.TypeID = t.TypeID
GROUP BY t.Name
ORDER BY TotalValue    DESC,    -- most valuable type first
         EquipmentType ASC;     -- ties alphabetically
GO

/* Q2. Heaviest lab users
   Aggregates: COUNT(DISTINCT), SUM
   GROUP BY several columns, HAVING filters groups, ORDER BY DESC */
SELECT  u.UserID,
        u.FirstName + N' ' + u.LastName   AS LabUser,
        u.Role,
        COUNT(DISTINCT b.BookingID)       AS Bookings,
        SUM(bi.Hours)                     AS EquipmentHours,
        SUM(bi.Hours * bi.HourlyRate)     AS TotalCost
FROM    dbo.Users        AS u
JOIN    dbo.Bookings     AS b  ON b.UserID     = u.UserID
JOIN    dbo.BookingItems AS bi ON bi.BookingID = b.BookingID
GROUP BY u.UserID, u.FirstName, u.LastName, u.Role
HAVING  SUM(bi.Hours * bi.HourlyRate) > 50                -- only users whose bookings cost > 50 EUR
ORDER BY TotalCost DESC;
GO

/* Q3. Monthly lab usage report
   Aggregates: COUNT, SUM, AVG
   GROUP BY two expressions (year, month), ORDER BY ASC (chronological) */
SELECT  YEAR(StartTime)                                            AS UsageYear,
        MONTH(StartTime)                                           AS UsageMonth,
        COUNT(*)                                                   AS Bookings,
        SUM(TotalCost)                                             AS Cost,
        CAST(AVG(DATEDIFF(MINUTE, StartTime, EndTime) / 60.0) AS DECIMAL(5,2)) AS AvgSessionHours
FROM    dbo.Bookings
GROUP BY YEAR(StartTime), MONTH(StartTime)
ORDER BY UsageYear ASC, UsageMonth ASC;
GO

/* Q4. Maintenance report per equipment type
   Aggregates: COUNT, SUM, AVG, MAX */
SELECT  t.Name                                       AS EquipmentType,
        COUNT(m.LogID)                               AS Repairs,
        ISNULL(SUM(m.RepairCost), 0)                 AS RepairCostTotal,
        CAST(AVG(CAST(m.Severity AS DECIMAL(3,1))) AS DECIMAL(3,2)) AS AvgSeverity,
        MAX(m.ReportedAt)                            AS LastReported
FROM    dbo.EquipmentTypes  AS t
JOIN    dbo.Equipment       AS e ON e.TypeID      = t.TypeID
JOIN    dbo.MaintenanceLogs AS m ON m.EquipmentID = e.EquipmentID
GROUP BY t.Name
ORDER BY RepairCostTotal DESC;
GO

/* Q5. PAGINATION with OFFSET ... FETCH NEXT
   The equipment catalogue, 5 items per page, sorted by name.
   Change @PageNumber to move between pages (1, 2, 3). */
DECLARE @PageNumber INT = 2,
        @PageSize   INT = 5;

SELECT  EquipmentID, Name, Manufacturer, HourlyRate, Status
FROM    dbo.Equipment
ORDER BY Name ASC                                -- ORDER BY is required for OFFSET/FETCH
OFFSET (@PageNumber - 1) * @PageSize ROWS        -- skip the previous pages
FETCH NEXT @PageSize ROWS ONLY;                  -- take one page
GO

/* Q6. PAGINATION with TOP: the 5 most used items (by booked hours) */
SELECT TOP (5)
        e.Name,
        COUNT(bi.BookingItemID)        AS TimesBooked,
        SUM(bi.Hours)                  AS HoursBooked,
        SUM(bi.Hours * bi.HourlyRate)  AS Revenue
FROM    dbo.BookingItems AS bi
JOIN    dbo.Equipment    AS e ON e.EquipmentID = bi.EquipmentID
GROUP BY e.Name
ORDER BY HoursBooked DESC, Revenue DESC;
GO

/* Q7. Using the functions and procedures from file 02 */
-- Scalar function: is the Yaskawa free on 11 Dec 12:00-14:00? (0 -> booking 14 overlaps)
SELECT dbo.fn_IsEquipmentAvailable(1, '2026-12-11 12:00', '2026-12-11 14:00') AS YaskawaFree_11Dec,
       dbo.fn_IsEquipmentAvailable(1, '2026-12-12 12:00', '2026-12-12 14:00') AS YaskawaFree_12Dec;

-- Scalar function inside a query: which items are free on 14 Dec, 10:00-13:00?
SELECT EquipmentID, Name,
       dbo.fn_IsEquipmentAvailable(EquipmentID, '2026-12-14 10:00', '2026-12-14 13:00') AS IsFree
FROM   dbo.Equipment
ORDER BY IsFree DESC, Name ASC;

-- Table-valued function: usage of all mobile robots
SELECT * FROM dbo.fn_EquipmentUsageByType(3);

-- Stored procedures
EXEC dbo.usp_GetUserBookingHistory @UserID = 1;

DECLARE @Total INT;
EXEC dbo.usp_GetEquipmentPage @PageNumber = 1, @PageSize = 5, @TotalItems = @Total OUTPUT;
SELECT @Total AS TotalItemsInCatalogue;
GO
