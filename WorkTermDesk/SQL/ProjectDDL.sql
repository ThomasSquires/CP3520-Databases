-- --------------------------------------------------------------------
-- ProjectDDL.sql
-- Creates and populates the database
-- --------------------------------------------------------------------

DROP DATABASE IF EXISTS workterm_db;
CREATE DATABASE workterm_db;
USE workterm_db;

-- ---------------------------------------------------------------------
-- TABLES
-- ---------------------------------------------------------------------

CREATE TABLE Coordinators (
    coordinator_id   INT PRIMARY KEY AUTO_INCREMENT,
    name             VARCHAR(100) NOT NULL,
    office_location  VARCHAR(100),
    contact_info     VARCHAR(100)
);

CREATE TABLE Employers (
    employer_id        INT PRIMARY KEY AUTO_INCREMENT,
    organization_name  VARCHAR(100) NOT NULL,
    industry_sector    VARCHAR(50),
    contact_person     VARCHAR(100),
    contact_info       VARCHAR(100),
    employer_status    ENUM('Active','Inactive','Pending') NOT NULL DEFAULT 'Pending'
);

CREATE TABLE Students (
    student_id        INT PRIMARY KEY AUTO_INCREMENT,
    name              VARCHAR(100) NOT NULL,
    program           VARCHAR(100),
    year_of_study     INT,
    gpa               DECIMAL(3,2),
    contact_info      VARCHAR(100),
    work_term_status  ENUM('Not Started','In Progress','Completed') NOT NULL DEFAULT 'Not Started'
);

-- Employer 1 - advertises--> N Positions
-- Coordinator 1 - approves--> N Positions (NULL until a coordinator reviews it)
-- approval_status is an extra column so coordinators can approve/reject postings

CREATE TABLE Positions (
    position_id         INT PRIMARY KEY AUTO_INCREMENT,
    employer_id         INT NOT NULL,
    coordinator_id      INT NULL,
    job_title           VARCHAR(100) NOT NULL,
    location            VARCHAR(100),
    salary_wage         DECIMAL(10,2),
    number_of_openings  INT NOT NULL DEFAULT 1,
    semester_offered    VARCHAR(20),
    approval_status     ENUM('Pending','Approved','Rejected') NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (employer_id)    REFERENCES Employers(employer_id),
    FOREIGN KEY (coordinator_id) REFERENCES Coordinators(coordinator_id)
);

-- Student 1 - submits--> N Applications ; Position 1 - receives--> N Applications
CREATE TABLE Applications (
    application_id      INT PRIMARY KEY AUTO_INCREMENT,
    student_id          INT NOT NULL,
    position_id         INT NOT NULL,
    application_date    DATE,
    application_status  ENUM('Submitted','Under Review','Interview','Offered','Hired','Rejected')
                        NOT NULL DEFAULT 'Submitted',
    interview_status    ENUM('Not Scheduled','Scheduled','Completed') NOT NULL DEFAULT 'Not Scheduled',
    FOREIGN KEY (student_id)  REFERENCES Students(student_id),
    FOREIGN KEY (position_id) REFERENCES Positions(position_id)
);

-- Student 1 - completes--> N WorkTerms ; Position 1 - based on--> N WorkTerms
CREATE TABLE WorkTerms (
    work_term_id       INT PRIMARY KEY AUTO_INCREMENT,
    student_id         INT NOT NULL,
    position_id        INT NOT NULL,
    start_date         DATE,
    end_date           DATE,
    evaluation_status  ENUM('Not Evaluated','Evaluated') NOT NULL DEFAULT 'Not Evaluated',
    completion_status  ENUM('In Progress','Completed','Incomplete') NOT NULL DEFAULT 'In Progress',
    FOREIGN KEY (student_id)  REFERENCES Students(student_id),
    FOREIGN KEY (position_id) REFERENCES Positions(position_id)
);

-- ---------------------------------------------------------------------
-- SAMPLE DATA
-- ---------------------------------------------------------------------

INSERT INTO Coordinators (name, office_location, contact_info) VALUES
('Dr. Sarah Smith',  'Room A101', 'ssmith@ed.ca'),
('Mark Leblanc',     'Room B105', 'mleblanc@ed.ca'),
('Julie Thibodeau',  'Room C210', 'jthibodeau@ed.ca');

INSERT INTO Employers (organization_name, industry_sector, contact_person, contact_info, employer_status) VALUES
('TechNova Inc.',            'Software',    'Priya Patel',   'hr@technova.com',     'Active'),
('GreenCo Environmental',    'Environment', 'Tom Richard',   'jobs@greenco.com',    'Active'),
('Maritime Health Network',  'Healthcare',  'Dr. Anne Hache','careers@mhn.ca',      'Active'),
('BlueWave Finance',         'Finance',     'Kevin Arsenault','hr@bluewave.ca',     'Active'),
('NorthStar Engineering',    'Engineering', 'Rita Savoie',   'info@northstar.ca',   'Inactive'),
('Acadia Media',             'Media',       'Paul Landry',   'hello@acadiamedia.ca','Pending');

INSERT INTO Students (name, program, year_of_study, gpa, contact_info, work_term_status) VALUES
('Ava Martin',     'Computer Science', 3, 3.80, 'ava@ed.ca',    'In Progress'),
('Liam Chen',      'Engineering',      2, 3.40, 'liam@ed.ca',   'In Progress'),
('Noah Roy',       'Business',         3, 3.10, 'noah@ed.ca',   'Not Started'),
('Emma Gallant',   'Computer Science', 4, 3.90, 'emma@ed.ca',   'Completed'),
('Lucas Bourque',  'Engineering',      3, 2.90, 'lucas@ed.ca',  'In Progress'),
('Olivia Doucet',  'Health Sciences',  2, 3.60, 'olivia@ed.ca', 'In Progress'),
('Ethan Cormier',  'Business',         4, 3.30, 'ethan@ed.ca',  'In Progress'),
('Mia Leger',      'Computer Science', 2, 3.70, 'mia@ed.ca',    'Not Started');

INSERT INTO Positions (employer_id, coordinator_id, job_title, location, salary_wage, number_of_openings, semester_offered, approval_status) VALUES
(1, 1,    'Junior Developer',        'Moncton',      22.00, 2, 'Winter 2025', 'Approved'),  -- 1
(1, 1,    'QA Analyst',              'Moncton',      20.00, 1, 'Summer 2025', 'Approved'),  -- 2
(2, 2,    'Field Assistant',         'Halifax',      18.00, 3, 'Summer 2025', 'Approved'),  -- 3
(3, 2,    'Health Data Intern',      'Fredericton',  21.00, 1, 'Fall 2025',   'Approved'),  -- 4
(4, 3,    'Financial Analyst Intern','Saint John',   23.50, 2, 'Winter 2026', 'Approved'),  -- 5
(5, 1,    'Civil Design Assistant',  'Moncton',      24.00, 1, 'Fall 2025',   'Approved'),  -- 6
(1, NULL, 'Data Analyst',            'Moncton',      23.50, 1, 'Winter 2026', 'Pending'),   -- 7
(2, NULL, 'GIS Technician',          'Halifax',      19.50, 2, 'Summer 2026', 'Pending'),   -- 8
(4, 3,    'Marketing Assistant',     'Saint John',   17.50, 1, 'Winter 2026', 'Rejected'),  -- 9
(3, 2,    'Research Assistant',      'Moncton',      20.50, 2, 'Winter 2026', 'Approved');  -- 10

INSERT INTO Applications (student_id, position_id, application_date, application_status, interview_status) VALUES
(1, 1,  '2024-10-01', 'Hired',        'Completed'),     -- 1
(4, 1,  '2024-10-02', 'Hired',        'Completed'),     -- 2
(3, 1,  '2024-10-03', 'Rejected',     'Completed'),     -- 3
(2, 2,  '2025-03-02', 'Hired',        'Completed'),     -- 4
(5, 3,  '2025-03-05', 'Hired',        'Completed'),     -- 5
(7, 3,  '2025-03-06', 'Hired',        'Completed'),     -- 6
(3, 3,  '2025-03-07', 'Rejected',     'Not Scheduled'), -- 7
(6, 4,  '2025-08-10', 'Hired',        'Completed'),     -- 8
(8, 4,  '2025-08-11', 'Interview',    'Scheduled'),     -- 9
(5, 5,  '2025-10-01', 'Interview',    'Scheduled'),     -- 10
(3, 5,  '2025-10-02', 'Offered',      'Completed'),     -- 11
(4, 5,  '2025-10-03', 'Hired',        'Completed'),     -- 12
(7, 6,  '2025-08-12', 'Hired',        'Completed'),     -- 13
(2, 10, '2025-10-05', 'Under Review', 'Not Scheduled'), -- 14
(8, 10, '2025-10-06', 'Interview',    'Scheduled'),     -- 15
(1, 5,  '2025-10-04', 'Submitted',    'Not Scheduled'); -- 16

INSERT INTO WorkTerms (student_id, position_id, start_date, end_date, evaluation_status, completion_status) VALUES
(1, 1, '2025-01-06', '2025-04-25', 'Evaluated',     'Completed'),    -- 1
(4, 1, '2025-01-06', '2025-04-25', 'Evaluated',     'Completed'),    -- 2
(2, 2, '2025-05-05', '2025-08-22', 'Evaluated',     'Completed'),    -- 3
(5, 3, '2025-05-05', '2025-08-22', 'Evaluated',     'Completed'),    -- 4
(7, 3, '2025-05-05', '2025-08-22', 'Evaluated',     'Completed'),    -- 5
(6, 4, '2025-09-02', '2025-12-19', 'Not Evaluated', 'In Progress'),  -- 6
(7, 6, '2025-09-02', '2025-12-19', 'Not Evaluated', 'In Progress'),  -- 7
(4, 2, '2025-05-05', '2025-08-22', 'Evaluated',     'Completed'),    -- 8
(4, 5, '2026-01-05', '2026-04-24', 'Evaluated',     'Completed'),    -- 9
(5, 6, '2025-09-02', '2025-12-19', 'Not Evaluated', 'Incomplete');   -- 10
