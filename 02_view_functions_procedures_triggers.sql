USE RoboticsLabDB;
GO

/* 
   VIEW — combines 3 tables with JOIN:
   Projects  <->  ProjectMembers (junction)  <->  Users
   Shows every project team as one readable result. */
   
CREATE OR ALTER VIEW dbo.vw_ProjectTeams
AS
SELECT  p.ProjectID,
        p.Title                          AS ProjectTitle,
        p.SupervisorName,
        p.Budget,
        u.UserID,
        u.FirstName + N' ' + u.LastName  AS MemberName,
        u.Role                           AS UserRole,
        u.StudyProgram,
        pm.MemberRole,
        pm.JoinedAt
FROM    dbo.Projects       AS p
JOIN    dbo.ProjectMembers AS pm ON pm.ProjectID = p.ProjectID
JOIN    dbo.Users          AS u  ON u.UserID     = pm.UserID;
GO

/* FUNCTION 1 — scalar function: is a piece of equipment free?
   Returns 1 if the item is 'Available' and no active booking overlaps the
   requested time window, otherwise 0. */

CREATE OR ALTER FUNCTION dbo.fn_IsEquipmentAvailable
(
    @EquipmentID INT,
    @StartTime   DATETIME2(0),
    @EndTime     DATETIME2(0)
)
RETURNS BIT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.Equipment
                   WHERE EquipmentID = @EquipmentID AND Status = 'Available')
        RETURN 0;

    IF EXISTS (SELECT 1
               FROM   dbo.BookingItems AS bi
               JOIN   dbo.Bookings     AS b ON b.BookingID = bi.BookingID
               WHERE  bi.EquipmentID = @EquipmentID
                 AND  b.Status IN ('Pending','Approved','Active')
                 AND  b.StartTime < @EndTime
                 AND  b.EndTime   > @StartTime)
        RETURN 0;

    RETURN 1;
END;
GO

/*FUNCTION 2 — inline table-valued function
   Usage statistics of all equipment of one type.*/

CREATE OR ALTER FUNCTION dbo.fn_EquipmentUsageByType (@TypeID INT)
RETURNS TABLE
AS
RETURN
(
    SELECT  e.EquipmentID,
            e.Name,
            e.Status,
            e.HourlyRate,
            COUNT(bi.BookingItemID)                  AS TimesBooked,
            ISNULL(SUM(bi.Hours), 0)                 AS HoursBooked,
            ISNULL(SUM(bi.Hours * bi.HourlyRate), 0) AS Revenue
    FROM    dbo.Equipment    AS e
    LEFT JOIN dbo.BookingItems AS bi ON bi.EquipmentID = e.EquipmentID
    WHERE   e.TypeID = @TypeID
    GROUP BY e.EquipmentID, e.Name, e.Status, e.HourlyRate
);
GO

/* STORED PROCEDURE 1
   Booking history of one user: each booking with its items, hours and cost. */

CREATE OR ALTER PROCEDURE dbo.usp_GetUserBookingHistory
    @UserID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserID = @UserID)
    BEGIN
        RAISERROR(N'User %d does not exist.', 16, 1, @UserID);
        RETURN;
    END

    SELECT  b.BookingID,
            b.StartTime,
            b.EndTime,
            b.Status,
            ISNULL(p.Title, N'(personal)') AS Project,
            COUNT(bi.BookingItemID)        AS ItemsBooked,
            b.TotalCost
    FROM    dbo.Bookings      AS b
    LEFT JOIN dbo.Projects    AS p  ON p.ProjectID  = b.ProjectID
    JOIN    dbo.BookingItems  AS bi ON bi.BookingID = b.BookingID
    WHERE   b.UserID = @UserID
    GROUP BY b.BookingID, b.StartTime, b.EndTime, b.Status, p.Title, b.TotalCost
    ORDER BY b.StartTime DESC;

    SELECT  SUM(TotalCost) AS TotalCostOfAllBookings
    FROM    dbo.Bookings
    WHERE   UserID = @UserID AND Status <> 'Cancelled';
END;
GO

/*  STORED PROCEDURE 2 — parameters + OUTPUT parameter
   One page of the equipment catalogue (pagination inside a procedure). */

CREATE OR ALTER PROCEDURE dbo.usp_GetEquipmentPage
    @PageNumber INT = 1,
    @PageSize   INT = 5,
    @TotalItems INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber < 1 SET @PageNumber = 1;
    IF @PageSize   < 1 SET @PageSize   = 5;

    SELECT @TotalItems = COUNT(*) FROM dbo.Equipment WHERE Status <> 'Retired';

    SELECT  e.EquipmentID, e.Name, t.Name AS EquipmentType, e.HourlyRate, e.Status
    FROM    dbo.Equipment      AS e
    JOIN    dbo.EquipmentTypes AS t ON t.TypeID = e.TypeID
    WHERE   e.Status <> 'Retired'
    ORDER BY e.Name ASC
    OFFSET (@PageNumber - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END;
GO

/*  TRIGGER 1 — keeps Bookings.TotalCost correct automatically.
   Fires after INSERT / UPDATE / DELETE on BookingItems and recalculates
   TotalCost = SUM(Hours * HourlyRate) for every affected booking.
   inserted / deleted = special tables holding the new / old rows. */

CREATE OR ALTER TRIGGER dbo.trg_BookingItems_RecalcCost
ON dbo.BookingItems
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE b
    SET    b.TotalCost = ISNULL((SELECT SUM(bi.Hours * bi.HourlyRate)
                                 FROM   dbo.BookingItems AS bi
                                 WHERE  bi.BookingID = b.BookingID), 0)
    FROM   dbo.Bookings AS b
    WHERE  b.BookingID IN (SELECT BookingID FROM inserted
                           UNION
                           SELECT BookingID FROM deleted);
END;
GO

/*  TRIGGER 2 — audit log of equipment status changes.
   Each time Equipment.Status changes (e.g. Maintenance -> Available),
   the old and new status are written into EquipmentStatusHistory. */

CREATE OR ALTER TRIGGER dbo.trg_Equipment_StatusAudit
ON dbo.Equipment
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(Status)
    BEGIN
        INSERT INTO dbo.EquipmentStatusHistory (EquipmentID, OldStatus, NewStatus)
        SELECT  i.EquipmentID, d.Status, i.Status
        FROM    inserted AS i
        JOIN    deleted  AS d ON d.EquipmentID = i.EquipmentID
        WHERE   i.Status <> d.Status;
    END
END;
GO
