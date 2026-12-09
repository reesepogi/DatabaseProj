USE RoboticsLabDB;
GO

/* JOINS OF TWO TABLES */

/* J1. INNER JOIN — only rows that match in BOTH tables:
   every item with the name of its type */
SELECT  e.EquipmentID, e.Name, t.Name AS EquipmentType, e.HourlyRate, e.Status
FROM    dbo.Equipment      AS e
INNER JOIN dbo.EquipmentTypes AS t ON t.TypeID = e.TypeID
ORDER BY t.Name ASC, e.Name ASC;
GO

/* J2. LEFT JOIN — ALL rows from the left table, NULLs where there is no match:
   all users with their bookings (users who never booked show NULL) */
SELECT  u.UserID,
        u.FirstName + N' ' + u.LastName AS LabUser,
        u.Role,
        b.BookingID,
        b.StartTime,
        b.TotalCost
FROM    dbo.Users    AS u
LEFT JOIN dbo.Bookings AS b ON b.UserID = u.UserID
ORDER BY u.UserID, b.StartTime;

-- LEFT JOIN + IS NULL = "rows with no match": users who have never booked anything
SELECT  u.UserID, u.FirstName, u.LastName, u.Role
FROM    dbo.Users    AS u
LEFT JOIN dbo.Bookings AS b ON b.UserID = u.UserID
WHERE   b.BookingID IS NULL;
GO

/* J3. RIGHT JOIN — ALL rows from the right table:
   all equipment with its repairs (items never repaired show NULL) */
SELECT  e.Name, m.ReportedAt, m.IssueDescription, m.RepairCost
FROM    dbo.MaintenanceLogs AS m
RIGHT JOIN dbo.Equipment    AS e ON e.EquipmentID = m.EquipmentID
ORDER BY e.Name;
GO

-- J4. LEFT JOIN with aggregation: items per type, types with 0 items (Exoskeleton) are kept
SELECT  t.Name AS EquipmentType, COUNT(e.EquipmentID) AS Items
FROM    dbo.EquipmentTypes AS t
LEFT JOIN dbo.Equipment    AS e ON e.TypeID = t.TypeID
GROUP BY t.Name
ORDER BY Items DESC;
GO

/* J5. FULL OUTER JOIN — all rows from both sides:
   projects without bookings (Smart Gripper) AND bookings without a project (personal) */
SELECT  p.Title AS Project, b.BookingID, b.StartTime, b.TotalCost
FROM    dbo.Projects AS p
FULL OUTER JOIN dbo.Bookings AS b ON b.ProjectID = p.ProjectID
ORDER BY p.Title, b.StartTime;
GO

/* JOINS OF THREE (OR MORE) TABLES */

/* J6. What was reserved in each booking — resolving MANY-TO-MANY #1
   Bookings -> BookingItems (junction) -> Equipment */
SELECT  b.BookingID,
        b.StartTime,
        e.Name                    AS Equipment,
        bi.Hours,
        bi.HourlyRate,
        bi.Hours * bi.HourlyRate  AS LineCost
FROM    dbo.Bookings     AS b
INNER JOIN dbo.BookingItems AS bi ON bi.BookingID  = b.BookingID
INNER JOIN dbo.Equipment    AS e  ON e.EquipmentID = bi.EquipmentID
ORDER BY b.StartTime DESC, e.Name;
GO

/* J7. Who works on which project — resolving MANY-TO-MANY #2
   Users -> ProjectMembers (junction) -> Projects */
SELECT  u.FirstName + N' ' + u.LastName AS LabUser,
        p.Title                         AS Project,
        pm.MemberRole
FROM    dbo.Users          AS u
INNER JOIN dbo.ProjectMembers AS pm ON pm.UserID    = u.UserID
INNER JOIN dbo.Projects       AS p  ON p.ProjectID  = pm.ProjectID
ORDER BY LabUser, p.Title;
GO

/* J8. Four tables + aggregation: how much of each budget each project has used
   Projects -> Bookings -> BookingItems -> Equipment */
SELECT  p.Title                                        AS Project,
        p.Budget,
        COUNT(DISTINCT b.BookingID)                    AS Bookings,
        COUNT(DISTINCT e.EquipmentID)                  AS DifferentItemsUsed,
        SUM(bi.Hours * bi.HourlyRate)                  AS Spent,
        p.Budget - SUM(bi.Hours * bi.HourlyRate)       AS Remaining
FROM    dbo.Projects     AS p
INNER JOIN dbo.Bookings     AS b  ON b.ProjectID   = p.ProjectID
INNER JOIN dbo.BookingItems AS bi ON bi.BookingID  = b.BookingID
INNER JOIN dbo.Equipment    AS e  ON e.EquipmentID = bi.EquipmentID
GROUP BY p.Title, p.Budget
ORDER BY Spent DESC;
GO

/* VIEW (created in file 02): vw_ProjectTeams = Projects + ProjectMembers + Users
   A view is a saved SELECT that can be queried like a table. */
SELECT * FROM dbo.vw_ProjectTeams ORDER BY ProjectTitle, MemberRole, MemberName;

-- Team size per project, using the view
SELECT  ProjectTitle, COUNT(*) AS TeamSize
FROM    dbo.vw_ProjectTeams
GROUP BY ProjectTitle
ORDER BY TeamSize DESC, ProjectTitle ASC;

-- Whole team of each project in one line (SQL Server 2017+)
SELECT  ProjectTitle,
        STRING_AGG(MemberName + N' (' + MemberRole + N')', N', ')
            WITHIN GROUP (ORDER BY MemberRole, MemberName) AS Team
FROM    dbo.vw_ProjectTeams
GROUP BY ProjectTitle
ORDER BY ProjectTitle;
GO
