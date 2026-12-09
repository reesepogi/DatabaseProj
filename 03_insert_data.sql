USE RoboticsLabDB;
GO

-- Equipment types (ID 8 "Exoskeleton" has no equipment yet -> LEFT JOIN demo)
INSERT INTO dbo.EquipmentTypes (Name, Description, MaxBookingHours)
VALUES
    (N'Industrial Robot',    N'6-axis industrial manipulators',            8),   -- 1
    (N'Collaborative Robot', N'Cobots that can work next to people',       8),   -- 2
    (N'Mobile Robot',        N'Wheeled and legged mobile platforms',       6),   -- 3
    (N'Sensor',              N'Cameras, LiDARs, force/torque sensors',    24),   -- 4
    (N'Computing Board',     N'Embedded computers for robots',            72),   -- 5
    (N'3D Printer',          N'FDM printers for prototyping parts',       24),   -- 6
    (N'Drone',               N'Small indoor quadcopters',                  3),   -- 7
    (N'Exoskeleton',         NULL,                                         4);   -- 8
GO

-- Equipment
INSERT INTO dbo.Equipment
    (TypeID, Name, SerialNumber, Manufacturer, PurchaseDate, PurchasePrice, HourlyRate, RequiresTraining, Status)
VALUES
    (1, N'Yaskawa Motoman GP7',     'RLAB-2021-01', N'Yaskawa',                   '2021-09-01', 32000.00, 25.00, 1, 'Available'),   -- 1
    (1, N'KUKA KR 6 R900',          'RLAB-2019-02', N'KUKA',                      '2019-03-15', 28500.00, 22.00, 1, 'Available'),   -- 2
    (2, N'Universal Robots UR5e',   'RLAB-2022-03', N'Universal Robots',          '2022-02-10', 35000.00, 20.00, 1, 'Available'),   -- 3
    (2, N'ABB YuMi IRB 14000',      'RLAB-2020-04', N'ABB',                       '2020-11-20', 45000.00, 30.00, 1, 'Maintenance'), -- 4
    (3, N'TurtleBot 4 (unit A)',    'RLAB-2023-05', N'Clearpath Robotics',        '2023-05-05',  2100.00,  6.00, 0, 'Available'),   -- 5
    (3, N'TurtleBot 4 (unit B)',    'RLAB-2023-06', N'Clearpath Robotics',        '2023-05-05',  2100.00,  6.00, 0, 'Available'),   -- 6
    (3, N'Unitree Go2 quadruped',   'RLAB-2024-07', N'Unitree',                   '2024-03-01',  2800.00, 10.00, 1, 'Available'),   -- 7
    (4, N'Intel RealSense D435i',   'RLAB-2022-08', N'Intel',                     '2022-09-12',   420.00,  2.00, 0, 'Available'),   -- 8
    (4, N'Ouster OS1-64 LiDAR',     'RLAB-2023-09', N'Ouster',                    '2023-01-18',  9000.00,  8.00, 0, 'Available'),   -- 9
    (4, N'ATI Mini45 F/T sensor',   'RLAB-2021-10', N'ATI Industrial Automation', '2021-06-30',  5200.00,  5.00, 1, 'Available'),   -- 10
    (5, N'NVIDIA Jetson Orin Nano', 'RLAB-2023-11', N'NVIDIA',                    '2023-10-02',   520.00,  1.50, 0, 'Available'),   -- 11
    (5, N'Raspberry Pi 5 kit',      'RLAB-2024-12', N'Raspberry Pi',              '2024-01-15',   120.00,  0.50, 0, 'Available'),   -- 12
    (6, N'Prusa MK4',               'RLAB-2023-13', N'Prusa Research',            '2023-07-07',  1100.00,  3.00, 0, 'Available'),   -- 13
    (6, N'Bambu Lab X1 Carbon',     'RLAB-2024-14', N'Bambu Lab',                 '2024-02-20',  1500.00,  3.50, 0, 'Available'),   -- 14
    (7, N'DJI Tello EDU',           'RLAB-2020-15', N'DJI',                       '2020-04-14',   180.00,  2.50, 0, 'Retired'),     -- 15
    (7, N'Crazyflie 2.1',           'RLAB-2022-16', N'Bitcraze',                  '2022-11-11',   230.00,  2.50, 0, 'Available');   -- 16
GO

-- Users (7 = lab technician; 12 has never booked anything -> LEFT JOIN demo)
INSERT INTO dbo.Users (FirstName, LastName, Email, Role, StudyProgram, YearOfStudy, RegisteredAt)
VALUES
    (N'Lukas',   N'Kazlauskas', 'lukas.kazlauskas@example.com',  'Student',    N'Artificial Intelligence', 3,    '2025-09-02 10:00:00'), -- 1
    (N'Emma',    N'Johnson',    'emma.johnson@example.com',      'Student',    N'Mechatronics',            2,    '2025-09-15 12:30:00'), -- 2
    (N'Mantas',  N'Jonaitis',   'mantas.jonaitis@example.com',   'Student',    N'Robotics',                4,    '2025-09-03 09:12:00'), -- 3
    (N'Sofia',   N'Rossi',      'sofia.rossi@example.com',       'Researcher', N'PhD in Robotics',         NULL, '2025-10-01 14:45:00'), -- 4
    (N'Tomas',   N'Petrauskas', 'tomas.petrauskas@example.com',  'Student',    N'Artificial Intelligence', 2,    '2025-10-11 11:20:00'), -- 5
    (N'Anna',    N'Kowalska',   'anna.kowalska@example.com',     'Student',    N'Mechatronics',            3,    '2025-10-25 16:05:00'), -- 6
    (N'Jonas',   N'Šimkus',     'jonas.simkus@example.com',      'Staff',      NULL,                       NULL, '2025-08-20 08:55:00'), -- 7
    (N'Laura',   N'Ozola',      'laura.ozola@example.com',       'Student',    N'Artificial Intelligence', 1,    '2025-11-02 19:40:00'), -- 8
    (N'Daniel',  N'García',     'daniel.garcia@example.com',     'Researcher', N'Postdoc, Aerial Robotics',NULL, '2026-01-30 12:00:00'), -- 9
    (N'Gabija',  N'Vaitkutė',   'gabija.vaitkute@example.com',   'Student',    N'Robotics',                3,    '2026-02-14 15:30:00'), -- 10
    (N'Marta',   N'Nováková',   'marta.novakova@example.com',    'Student',    N'Mechatronics',            4,    '2026-03-20 10:10:00'), -- 11
    (N'Paulius', N'Žukauskas',  'paulius.zukauskas@example.com', 'Student',    N'Artificial Intelligence', 1,    '2026-11-01 17:00:00'); -- 12
GO

-- Projects (ID 6 has no bookings yet -> FULL OUTER JOIN demo)
INSERT INTO dbo.Projects (Title, Description, SupervisorName, StartDate, EndDate, Budget)
VALUES
    (N'Autonomous Warehouse Navigation', N'SLAM and path planning for mobile robots in a mock warehouse.', N'Dr. R. Vaitkus',   '2026-01-10', NULL,         3000.00), -- 1
    (N'Vision-Guided Pick and Place',    N'Depth camera + robot arm sorting mixed objects.',             N'Prof. L. Morkūnas', '2026-02-01', NULL,         5000.00), -- 2
    (N'Quadruped Gait Learning',         N'Reinforcement learning of walking gaits, sim-to-real.',      N'Dr. I. Stankienė',  '2026-03-15', NULL,         4000.00), -- 3
    (N'Drone Swarm Formation',           N'Decentralised formation control for small quadcopters.',     N'Dr. R. Vaitkus',    '2026-04-01', '2026-09-30', 2000.00), -- 4
    (N'Human-Robot Collaboration Safety',N'Force-limited cobot tasks next to a human operator.',        N'Prof. L. Morkūnas', '2026-05-20', NULL,         6000.00), -- 5
    (N'Smart Gripper Design',            N'3D-printed soft gripper with embedded sensors.',             N'Dr. I. Stankienė',  '2026-09-01', NULL,         1500.00); -- 6
GO

-- ProjectMembers (junction table Users <-> Projects, MANY-TO-MANY)
INSERT INTO dbo.ProjectMembers (ProjectID, UserID, MemberRole, JoinedAt)
VALUES
    (1, 1,  'Leader', '2026-01-10'), (1, 5,  'Member', '2026-01-12'), (1, 8,  'Member', '2026-02-01'),
    (2, 3,  'Leader', '2026-02-01'), (2, 6,  'Member', '2026-02-03'), (2, 1,  'Member', '2026-03-01'),
    (3, 4,  'Leader', '2026-03-15'), (3, 10, 'Member', '2026-03-20'),
    (4, 9,  'Leader', '2026-04-01'), (4, 2,  'Member', '2026-04-02'), (4, 5,  'Member', '2026-04-05'),
    (5, 11, 'Leader', '2026-05-20'), (5, 6,  'Member', '2026-05-21'), (5, 4,  'Member', '2026-05-25'),
    (6, 10, 'Leader', '2026-09-01'), (6, 3,  'Member', '2026-09-02');
GO

-- Bookings (TotalCost left at default 0 -> the trigger fills it in)
INSERT INTO dbo.Bookings (UserID, ProjectID, BookedAt, StartTime, EndTime, Status)
VALUES
    (1,  1,    '2026-01-12 09:00', '2026-01-15 09:00', '2026-01-15 13:00', 'Completed'), -- 1
    (3,  2,    '2026-02-02 10:00', '2026-02-05 10:00', '2026-02-05 16:00', 'Completed'), -- 2
    (4,  3,    '2026-03-17 08:00', '2026-03-20 08:00', '2026-03-20 12:00', 'Completed'), -- 3
    (9,  4,    '2026-04-06 14:00', '2026-04-08 14:00', '2026-04-08 17:00', 'Completed'), -- 4
    (2,  NULL, '2026-04-20 12:00', '2026-04-22 12:00', '2026-04-22 14:00', 'Cancelled'), -- 5
    (11, 5,    '2026-05-21 09:00', '2026-05-25 09:00', '2026-05-25 15:00', 'Completed'), -- 6
    (6,  2,    '2026-06-01 10:00', '2026-06-03 10:00', '2026-06-03 14:00', 'Completed'), -- 7
    (5,  1,    '2026-06-15 13:00', '2026-06-18 13:00', '2026-06-18 18:00', 'Completed'), -- 8
    (10, 3,    '2026-07-03 09:00', '2026-07-07 09:00', '2026-07-07 11:00', 'Completed'), -- 9
    (1,  NULL, '2026-09-08 15:00', '2026-09-10 15:00', '2026-09-10 18:00', 'Completed'), -- 10
    (3,  2,    '2026-09-28 09:00', '2026-10-02 09:00', '2026-10-02 17:00', 'Completed'), -- 11
    (8,  1,    '2026-11-01 10:00', '2026-11-04 10:00', '2026-11-04 12:00', 'Completed'), -- 12
    (4,  5,    '2026-12-01 09:00', '2026-12-10 09:00', '2026-12-10 13:00', 'Approved'),  -- 13
    (6,  5,    '2026-12-02 10:00', '2026-12-11 10:00', '2026-12-11 16:00', 'Pending'),   -- 14
    (1,  1,    '2026-12-05 09:00', '2026-12-15 09:00', '2026-12-15 12:00', 'Pending');   -- 15
GO

-- BookingItems (junction table Bookings <-> Equipment). Fires the cost trigger.
INSERT INTO dbo.BookingItems (BookingID, EquipmentID, Hours, HourlyRate)
VALUES
    (1, 5, 4, 6.00),   (1, 8, 4, 2.00),
    (2, 3, 6, 20.00),  (2, 8, 6, 2.00),
    (3, 7, 4, 10.00),  (3, 11, 4, 1.50),
    (4, 16, 3, 2.50),
    (5, 13, 2, 3.00),
    (6, 3, 6, 20.00),  (6, 10, 6, 5.00),
    (7, 1, 4, 25.00),  (7, 8, 4, 2.00),
    (8, 5, 5, 6.00),   (8, 6, 5, 6.00),   (8, 9, 5, 8.00),
    (9, 7, 2, 10.00),
    (10, 14, 3, 3.50), (10, 12, 3, 0.50),
    (11, 1, 8, 25.00), (11, 2, 8, 22.00),
    (12, 11, 2, 1.50),
    (13, 3, 4, 20.00), (13, 10, 4, 5.00),
    (14, 1, 6, 25.00),
    (15, 5, 3, 6.00),  (15, 9, 3, 8.00);
GO

-- Maintenance logs (TechnicianID 7 = Jonas, NULL = external service; log 1 is still open)
INSERT INTO dbo.MaintenanceLogs (EquipmentID, TechnicianID, ReportedAt, ResolvedAt, IssueDescription, RepairCost, Severity)
VALUES
    (4,  7,    '2026-11-28 10:00', NULL,               N'Joint 3 encoder error, waiting for spare part.',     NULL,    4), -- 1
    (1,  7,    '2026-03-02 09:00', '2026-03-03 15:00', N'Gripper air leak repaired.',                         85.50,   2), -- 2
    (2,  7,    '2025-12-10 11:00', '2025-12-12 16:00', N'Annual calibration.',                                250.00,  1), -- 3
    (5,  7,    '2026-06-20 09:30', '2026-06-21 12:00', N'Battery replaced.',                                  140.00,  3), -- 4
    (9,  NULL, '2026-07-15 10:00', '2026-07-30 10:00', N'Sensor window scratched, replaced by manufacturer.', 1200.00, 4), -- 5
    (13, 7,    '2026-08-05 14:00', '2026-08-05 16:00', N'Nozzle clog cleared.',                               15.00,   1), -- 6
    (15, 7,    '2026-02-14 09:00', '2026-02-14 10:00', N'Motor burnt out, drone retired.',                    NULL,    5), -- 7
    (7,  NULL, '2026-07-10 09:00', '2026-07-20 17:00', N'Leg actuator overheating.',                          320.00,  3); -- 8
GO

-- Check: number of rows in every table
SELECT 'EquipmentTypes'  AS TableName, COUNT(*) AS RowsCount FROM dbo.EquipmentTypes  UNION ALL
SELECT 'Equipment',                    COUNT(*)              FROM dbo.Equipment       UNION ALL
SELECT 'Users',                        COUNT(*)              FROM dbo.Users           UNION ALL
SELECT 'Projects',                     COUNT(*)              FROM dbo.Projects        UNION ALL
SELECT 'ProjectMembers',               COUNT(*)              FROM dbo.ProjectMembers  UNION ALL
SELECT 'Bookings',                     COUNT(*)              FROM dbo.Bookings        UNION ALL
SELECT 'BookingItems',                 COUNT(*)              FROM dbo.BookingItems    UNION ALL
SELECT 'MaintenanceLogs',              COUNT(*)              FROM dbo.MaintenanceLogs;

-- Check: the trigger has calculated every booking cost
SELECT BookingID, UserID, Status, TotalCost FROM dbo.Bookings ORDER BY BookingID;
GO
