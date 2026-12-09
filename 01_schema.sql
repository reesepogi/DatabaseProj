
-- Create the database (dropped first so the script can be re-run)

USE master;
GO

IF DB_ID(N'RoboticsLabDB') IS NOT NULL
BEGIN
    ALTER DATABASE RoboticsLabDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE RoboticsLabDB;
END
GO

CREATE DATABASE RoboticsLabDB;
GO

USE RoboticsLabDB;
GO

-- 2. Tables — every table has an auto-incremented PK: INT IDENTITY(1,1)

-- Kinds of equipment (industrial robot, sensor, drone, ...)
CREATE TABLE dbo.EquipmentTypes (
    TypeID           INT IDENTITY(1,1) NOT NULL,
    Name             NVARCHAR(50)      NOT NULL,
    Description      NVARCHAR(255)     NULL,
    MaxBookingHours  SMALLINT          NOT NULL CONSTRAINT DF_EquipmentTypes_MaxHours DEFAULT (8),
    CONSTRAINT PK_EquipmentTypes PRIMARY KEY (TypeID),
    CONSTRAINT UQ_EquipmentTypes_Name UNIQUE (Name),                    -- unique index
    CONSTRAINT CK_EquipmentTypes_MaxHours CHECK (MaxBookingHours > 0)
);
GO

-- Physical items the lab owns (each belongs to one type -> one-to-many)
CREATE TABLE dbo.Equipment (
    EquipmentID       INT IDENTITY(1,1) NOT NULL,
    TypeID            INT               NOT NULL,
    Name              NVARCHAR(100)     NOT NULL,
    SerialNumber      CHAR(12)          NOT NULL,
    Manufacturer      NVARCHAR(60)      NOT NULL,
    PurchaseDate      DATE              NOT NULL,
    PurchasePrice     DECIMAL(10,2)     NOT NULL,
    HourlyRate        DECIMAL(6,2)      NOT NULL,   -- internal cost charged to a project per hour
    RequiresTraining  BIT               NOT NULL CONSTRAINT DF_Equipment_RequiresTraining DEFAULT (0),
    Status            VARCHAR(20)       NOT NULL CONSTRAINT DF_Equipment_Status DEFAULT ('Available'),
    CreatedAt         DATETIME2(0)      NOT NULL CONSTRAINT DF_Equipment_CreatedAt DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_Equipment PRIMARY KEY (EquipmentID),
    CONSTRAINT UQ_Equipment_SerialNumber UNIQUE (SerialNumber),        -- unique index
    CONSTRAINT FK_Equipment_EquipmentTypes FOREIGN KEY (TypeID)
        REFERENCES dbo.EquipmentTypes (TypeID),
    CONSTRAINT CK_Equipment_Price  CHECK (PurchasePrice >= 0 AND HourlyRate >= 0),
    CONSTRAINT CK_Equipment_Status CHECK (Status IN ('Available','InUse','Maintenance','Retired'))
);
GO

-- Lab users: students, researchers and staff (technicians)
CREATE TABLE dbo.Users (
    UserID        INT IDENTITY(1,1) NOT NULL,
    FirstName     NVARCHAR(50)      NOT NULL,
    LastName      NVARCHAR(50)      NOT NULL,
    Email         VARCHAR(100)      NOT NULL,
    Role          VARCHAR(20)       NOT NULL,
    StudyProgram  NVARCHAR(100)     NULL,
    YearOfStudy   TINYINT           NULL,
    RegisteredAt  DATETIME2(0)      NOT NULL CONSTRAINT DF_Users_RegisteredAt DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_Users PRIMARY KEY (UserID),
    CONSTRAINT CK_Users_Role CHECK (Role IN ('Student','Researcher','Staff')),
    CONSTRAINT CK_Users_Year CHECK (YearOfStudy BETWEEN 1 AND 6)
);
GO

-- Research / course projects that use the lab
CREATE TABLE dbo.Projects (
    ProjectID       INT IDENTITY(1,1) NOT NULL,
    Title           NVARCHAR(150)     NOT NULL,
    Description     NVARCHAR(MAX)     NULL,
    SupervisorName  NVARCHAR(100)     NOT NULL,
    StartDate       DATE              NOT NULL,
    EndDate         DATE              NULL,
    Budget          DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_Projects PRIMARY KEY (ProjectID),
    CONSTRAINT CK_Projects_Dates  CHECK (EndDate IS NULL OR EndDate >= StartDate),
    CONSTRAINT CK_Projects_Budget CHECK (Budget >= 0)
);
GO

-- Junction table: Users <-> Projects (MANY-TO-MANY)
-- A user can work on several projects, a project has several members.
CREATE TABLE dbo.ProjectMembers (
    ProjectMemberID  INT IDENTITY(1,1) NOT NULL,
    ProjectID        INT               NOT NULL,
    UserID           INT               NOT NULL,
    MemberRole       VARCHAR(20)       NOT NULL CONSTRAINT DF_ProjectMembers_Role DEFAULT ('Member'),
    JoinedAt         DATE              NOT NULL CONSTRAINT DF_ProjectMembers_JoinedAt DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_ProjectMembers PRIMARY KEY (ProjectMemberID),
    CONSTRAINT FK_ProjectMembers_Projects FOREIGN KEY (ProjectID)
        REFERENCES dbo.Projects (ProjectID) ON DELETE CASCADE,
    CONSTRAINT FK_ProjectMembers_Users FOREIGN KEY (UserID)
        REFERENCES dbo.Users (UserID) ON DELETE CASCADE,
    CONSTRAINT CK_ProjectMembers_Role CHECK (MemberRole IN ('Leader','Member'))
);
GO

-- A reservation of lab time by a user (optionally for a project)
CREATE TABLE dbo.Bookings (
    BookingID   INT IDENTITY(1,1) NOT NULL,
    UserID      INT               NOT NULL,
    ProjectID   INT               NULL,          -- NULL = personal booking, not for a project
    BookedAt    DATETIME2(0)      NOT NULL CONSTRAINT DF_Bookings_BookedAt DEFAULT (SYSDATETIME()),
    StartTime   DATETIME2(0)      NOT NULL,
    EndTime     DATETIME2(0)      NOT NULL,
    Status      VARCHAR(20)       NOT NULL CONSTRAINT DF_Bookings_Status DEFAULT ('Pending'),
    TotalCost   DECIMAL(10,2)     NOT NULL CONSTRAINT DF_Bookings_TotalCost DEFAULT (0),  -- kept up to date by a trigger
    CONSTRAINT PK_Bookings PRIMARY KEY (BookingID),
    CONSTRAINT FK_Bookings_Users FOREIGN KEY (UserID)
        REFERENCES dbo.Users (UserID),
    CONSTRAINT FK_Bookings_Projects FOREIGN KEY (ProjectID)
        REFERENCES dbo.Projects (ProjectID) ON DELETE SET NULL,   -- booking stays, link removed
    CONSTRAINT CK_Bookings_Time   CHECK (EndTime > StartTime),
    CONSTRAINT CK_Bookings_Status CHECK (Status IN ('Pending','Approved','Active','Completed','Cancelled'))
);
GO

-- Junction table: Bookings <-> Equipment (MANY-TO-MANY with extra attributes)
-- One booking can reserve several items, one item appears in many bookings.
CREATE TABLE dbo.BookingItems (
    BookingItemID  INT IDENTITY(1,1) NOT NULL,
    BookingID      INT               NOT NULL,
    EquipmentID    INT               NOT NULL,
    Hours          DECIMAL(5,2)      NOT NULL,
    HourlyRate     DECIMAL(6,2)      NOT NULL,   -- rate at the moment of booking
    CONSTRAINT PK_BookingItems PRIMARY KEY (BookingItemID),
    CONSTRAINT FK_BookingItems_Bookings FOREIGN KEY (BookingID)
        REFERENCES dbo.Bookings (BookingID) ON DELETE CASCADE,
    CONSTRAINT FK_BookingItems_Equipment FOREIGN KEY (EquipmentID)
        REFERENCES dbo.Equipment (EquipmentID),
    CONSTRAINT CK_BookingItems_Hours CHECK (Hours > 0)
);
GO

-- Repairs and service of equipment
CREATE TABLE dbo.MaintenanceLogs (
    LogID             INT IDENTITY(1,1) NOT NULL,
    EquipmentID       INT               NOT NULL,
    TechnicianID      INT               NULL,      -- NULL = external service company
    ReportedAt        DATETIME2(0)      NOT NULL CONSTRAINT DF_MaintenanceLogs_ReportedAt DEFAULT (SYSDATETIME()),
    ResolvedAt        DATETIME2(0)      NULL,      -- NULL = still open
    IssueDescription  NVARCHAR(MAX)     NOT NULL,
    RepairCost        DECIMAL(8,2)      NULL,
    Severity          TINYINT           NOT NULL,
    CONSTRAINT PK_MaintenanceLogs PRIMARY KEY (LogID),
    CONSTRAINT FK_MaintenanceLogs_Equipment FOREIGN KEY (EquipmentID)
        REFERENCES dbo.Equipment (EquipmentID) ON DELETE CASCADE,
    CONSTRAINT FK_MaintenanceLogs_Users FOREIGN KEY (TechnicianID)
        REFERENCES dbo.Users (UserID) ON DELETE SET NULL,
    CONSTRAINT CK_MaintenanceLogs_Severity CHECK (Severity BETWEEN 1 AND 5),
    CONSTRAINT CK_MaintenanceLogs_Dates    CHECK (ResolvedAt IS NULL OR ResolvedAt >= ReportedAt)
);
GO

-- Audit table filled automatically by the status-change trigger
CREATE TABLE dbo.EquipmentStatusHistory (
    HistoryID    INT IDENTITY(1,1) NOT NULL,
    EquipmentID  INT               NOT NULL,
    OldStatus    VARCHAR(20)       NOT NULL,
    NewStatus    VARCHAR(20)       NOT NULL,
    ChangedAt    DATETIME2(0)      NOT NULL CONSTRAINT DF_EquipmentStatusHistory_ChangedAt DEFAULT (SYSDATETIME()),
    ChangedBy    NVARCHAR(128)     NOT NULL CONSTRAINT DF_EquipmentStatusHistory_ChangedBy DEFAULT (SUSER_SNAME()),
    CONSTRAINT PK_EquipmentStatusHistory PRIMARY KEY (HistoryID)
    -- deliberately no FK: the history should survive even if the equipment is deleted
);
GO

-- 3. Indexes
--    PRIMARY KEY -> clustered unique index (automatic)
--    UNIQUE constraint -> unique non-clustered index (automatic:
--    UQ_EquipmentTypes_Name, UQ_Equipment_SerialNumber)
--    Below: explicit UNIQUE and NON-UNIQUE indexes.

-- UNIQUE indexes
CREATE UNIQUE NONCLUSTERED INDEX UX_Users_Email
    ON dbo.Users (Email);                                  -- one account per e-mail

CREATE UNIQUE NONCLUSTERED INDEX UX_ProjectMembers_Project_User
    ON dbo.ProjectMembers (ProjectID, UserID);             -- a user joins a project only once

CREATE UNIQUE NONCLUSTERED INDEX UX_BookingItems_Booking_Equipment
    ON dbo.BookingItems (BookingID, EquipmentID);          -- an item appears once per booking

CREATE UNIQUE NONCLUSTERED INDEX UX_MaintenanceLogs_OpenPerEquipment
    ON dbo.MaintenanceLogs (EquipmentID)
    WHERE ResolvedAt IS NULL;                              -- FILTERED: max. one OPEN repair per item
GO

-- NON-UNIQUE indexes (foreign keys, filters, sorting)
CREATE NONCLUSTERED INDEX IX_Equipment_TypeID     ON dbo.Equipment (TypeID);
CREATE NONCLUSTERED INDEX IX_Equipment_Status     ON dbo.Equipment (Status);
CREATE NONCLUSTERED INDEX IX_Equipment_Name       ON dbo.Equipment (Name);       -- ORDER BY Name / pagination
CREATE NONCLUSTERED INDEX IX_Users_LastName_FirstName ON dbo.Users (LastName, FirstName);
CREATE NONCLUSTERED INDEX IX_ProjectMembers_UserID    ON dbo.ProjectMembers (UserID);

CREATE NONCLUSTERED INDEX IX_Bookings_UserID_StartTime
    ON dbo.Bookings (UserID, StartTime DESC)
    INCLUDE (Status, TotalCost);                           -- covering index for "bookings of a user"

CREATE NONCLUSTERED INDEX IX_Bookings_ProjectID   ON dbo.Bookings (ProjectID);
CREATE NONCLUSTERED INDEX IX_Bookings_StartTime_EndTime
    ON dbo.Bookings (StartTime, EndTime);                  -- used by the availability (overlap) check
CREATE NONCLUSTERED INDEX IX_BookingItems_EquipmentID ON dbo.BookingItems (EquipmentID);
CREATE NONCLUSTERED INDEX IX_MaintenanceLogs_EquipmentID  ON dbo.MaintenanceLogs (EquipmentID);
CREATE NONCLUSTERED INDEX IX_MaintenanceLogs_TechnicianID ON dbo.MaintenanceLogs (TechnicianID);
CREATE NONCLUSTERED INDEX IX_EquipmentStatusHistory_EquipmentID ON dbo.EquipmentStatusHistory (EquipmentID);
GO

-- 4. Check: list all indexes that now exist

SELECT  t.name  AS TableName,
        i.name  AS IndexName,
        i.type_desc,
        i.is_unique,
        i.is_primary_key,
        i.has_filter
FROM    sys.indexes i
JOIN    sys.tables  t ON t.object_id = i.object_id
WHERE   i.name IS NOT NULL
ORDER BY t.name, i.is_primary_key DESC, i.name;
GO
