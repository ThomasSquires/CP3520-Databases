-- ---------------------------------------------------------------------
-- ProjectDML.sql
-- Sample queries for the Co-op / Work-Term Placement System
-- ---------------------------------------------------------------------

USE workterm_db;

-- ---------------------------------------------------------------------
-- STUDENT-FACING QUERIES
-- ---------------------------------------------------------------------

-- Q1: View all approved positions that still have openings available,
--     with the employer name and number of openings remaining.
SELECT p.position_id, p.job_title, e.organization_name, p.location,
       p.salary_wage, p.semester_offered,
       p.number_of_openings - COUNT(a.application_id) AS openings_remaining
FROM Positions p
JOIN Employers e ON p.employer_id = e.employer_id
LEFT JOIN Applications a
       ON a.position_id = p.position_id AND a.application_status = 'Hired'
WHERE p.approval_status = 'Approved'
GROUP BY p.position_id, p.job_title, e.organization_name, p.location,
         p.salary_wage, p.semester_offered, p.number_of_openings
HAVING openings_remaining > 0;

-- Q2: Search/filter approved positions located in Moncton that pay at
--     least $20/hour, highest paying first.
SELECT job_title, location, salary_wage, semester_offered
FROM Positions
WHERE approval_status = 'Approved'
  AND location = 'Moncton'
  AND salary_wage >= 20
ORDER BY salary_wage DESC;

-- Q3: Track the application status and interview status of every
--     application submitted by student 3 (Noah Roy).
SELECT p.job_title, e.organization_name, a.application_date,
       a.application_status, a.interview_status
FROM Applications a
JOIN Positions p ON a.position_id = p.position_id
JOIN Employers e ON p.employer_id = e.employer_id
WHERE a.student_id = 3
ORDER BY a.application_date;

-- Q4: Show the upcoming (scheduled) interviews for student 8 (Mia Leger).
SELECT p.job_title, e.organization_name, e.contact_person, e.contact_info
FROM Applications a
JOIN Positions p ON a.position_id = p.position_id
JOIN Employers e ON p.employer_id = e.employer_id
WHERE a.student_id = 8
  AND a.interview_status = 'Scheduled';

-- ---------------------------------------------------------------------
-- EMPLOYER-FACING QUERIES
-- ---------------------------------------------------------------------

-- Q5: Update an organization's profile (new contact person and contact
--     info for employer 1, TechNova).
UPDATE Employers
SET contact_person = 'Jordan Blanchard',
    contact_info   = 'careers@technova.com'
WHERE employer_id = 1;

-- Q6: Submit a new position advertisement for employer 1. It starts as
--     'Pending' with no coordinator until a coordinator reviews it.
INSERT INTO Positions (employer_id, job_title, location, salary_wage,
                       number_of_openings, semester_offered)
VALUES (1, 'Cloud Support Intern', 'Moncton', 22.50, 2, 'Summer 2026');

-- Q7: Review all applicants for employer 1's positions, with student
--     program and GPA, best GPA first.
SELECT p.job_title, s.name, s.program, s.year_of_study, s.gpa,
       a.application_status
FROM Applications a
JOIN Positions p ON a.position_id = p.position_id
JOIN Students s ON a.student_id = s.student_id
WHERE p.employer_id = 1
ORDER BY s.gpa DESC;

-- Q8: Identify the successful hires for employer 2 (GreenCo).
SELECT s.name, s.program, p.job_title, p.semester_offered
FROM Applications a
JOIN Positions p ON a.position_id = p.position_id
JOIN Students s ON a.student_id = s.student_id
WHERE p.employer_id = 2
  AND a.application_status = 'Hired';

-- ---------------------------------------------------------------------
-- COORDINATOR-FACING QUERIES
-- ---------------------------------------------------------------------

-- Q9: List all position postings that are waiting for approval, with
--     the employer that submitted them.
SELECT p.position_id, p.job_title, e.organization_name, p.semester_offered
FROM Positions p
JOIN Employers e ON p.employer_id = e.employer_id
WHERE p.approval_status = 'Pending';

-- Q10: Approve pending position 8 (use 'Rejected' instead to reject it),
--      recording coordinator 2 as the reviewer.
UPDATE Positions
SET approval_status = 'Approved',
    coordinator_id  = 2
WHERE position_id = 8;

-- Q11: Track each student's completed work terms against the
--      requirement of 3, and how many remain.
SELECT s.student_id, s.name, s.program,
       COUNT(w.work_term_id) AS terms_completed,
       2 - COUNT(w.work_term_id) AS terms_remaining
FROM Students s
LEFT JOIN WorkTerms w
       ON s.student_id = w.student_id AND w.completion_status = 'Completed'
GROUP BY s.student_id, s.name, s.program
ORDER BY terms_completed DESC;

-- Q12: Find students who have NOT yet met their work-term requirement
--      of 3 completed terms.
SELECT s.student_id, s.name, s.program, s.year_of_study
FROM Students s
LEFT JOIN WorkTerms w
       ON s.student_id = w.student_id AND w.completion_status = 'Completed'
GROUP BY s.student_id, s.name, s.program, s.year_of_study
HAVING COUNT(w.work_term_id) < 2coordinators;

-- ---------------------------------------------------------------------
-- REPORT QUERIES
-- ---------------------------------------------------------------------

-- Q13: Employer participation: for each employer, the number of
--      positions posted, how many were approved, and how many hires
--      resulted.
SELECT e.organization_name, e.employer_status,
       COUNT(DISTINCT p.position_id) AS positions_posted,
       COUNT(DISTINCT CASE WHEN p.approval_status = 'Approved'
                           THEN p.position_id END) AS positions_approved,
       COUNT(a.application_id) AS students_hired
FROM Employers e
LEFT JOIN Positions p ON e.employer_id = p.employer_id
LEFT JOIN Applications a
       ON a.position_id = p.position_id AND a.application_status = 'Hired'
GROUP BY e.employer_id, e.organization_name, e.employer_status
ORDER BY positions_posted DESC;

-- Q14: Student placement rate by program: the percentage of students
--      who have been hired for at least one position.
SELECT s.program,
       COUNT(DISTINCT s.student_id) AS total_students,
       COUNT(DISTINCT a.student_id) AS students_placed,
       ROUND(100 * COUNT(DISTINCT a.student_id)
                 / COUNT(DISTINCT s.student_id), 1) AS placement_rate_pct
FROM Students s
LEFT JOIN Applications a
       ON a.student_id = s.student_id AND a.application_status = 'Hired'
GROUP BY s.program;

-- Q15: Positions posted per semester, split into filled versus unfilled.
--      A position is "filled" when its hires equal or exceed its openings.
SELECT semester_offered,
       COUNT(*) AS positions_posted,
       SUM(is_filled) AS filled,
       COUNT(*) - SUM(is_filled) AS unfilled
FROM (
    SELECT p.position_id, p.semester_offered,
           CASE WHEN COUNT(a.application_id) >= p.number_of_openings
                THEN 1 ELSE 0 END AS is_filled
    FROM Positions p
    LEFT JOIN Applications a
           ON a.position_id = p.position_id AND a.application_status = 'Hired'
    GROUP BY p.position_id, p.semester_offered, p.number_of_openings
) AS position_fill
GROUP BY semester_offered
ORDER BY semester_offered;

-- Q16: Work-term completion rate by program: the percentage of work
--      terms that were completed.
SELECT s.program,
       COUNT(*) AS total_work_terms,
       SUM(w.completion_status = 'Completed') AS completed_terms,
       ROUND(100 * SUM(w.completion_status = 'Completed') / COUNT(*), 1)
             AS completion_rate_pct
FROM WorkTerms w
JOIN Students s ON w.student_id = s.student_id
GROUP BY s.program;
