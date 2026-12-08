<?php

const DB_HOST = '127.0.0.1';
const DB_PORT = 3306;
const DB_NAME = 'workterm_db';
const DB_USER = 'workterm_app';
const DB_PASS = 'CP3520';
const REQUIRED_WORK_TERMS = 2;
const DEBUG = true;             

function db() {
    static $pdo = null;
    if ($pdo === null) {
        $dsn = 'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME . ';charset=utf8mb4';
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_NUM,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]);
    }
    return $pdo;
}

function query_rows($sql, $params = []) {
    $stmt = db()->prepare($sql);
    $stmt->execute($params);
    return $stmt->fetchAll();
}

function run_change($sql, $params = []) {
    $stmt = db()->prepare($sql);
    $stmt->execute($params);
}

function record_exists($table, $column, $id) {
    return count(query_rows("SELECT 1 FROM $table WHERE $column = ?", [$id])) > 0;
}

function h($value) {
    return htmlspecialchars((string)$value, ENT_QUOTES, 'UTF-8');
}

function field($name) {
    return isset($_POST[$name]) ? trim($_POST[$name]) : '';
}

function int_field($name) {
    $value = filter_var(field($name), FILTER_VALIDATE_INT);
    return $value === false ? 0 : $value;
}

function number_field($name) {
    $value = filter_var(field($name), FILTER_VALIDATE_FLOAT);
    return $value === false ? null : $value;
}

function table_result($title, $columns, $rows) {
    return ['title' => $title, 'columns' => $columns, 'rows' => $rows, 'message' => '', 'error' => ''];
}

function message_result($title, $message) {
    return ['title' => $title, 'columns' => [], 'rows' => [], 'message' => $message, 'error' => ''];
}

function error_result($title, $error) {
    return ['title' => $title, 'columns' => [], 'rows' => [], 'message' => '', 'error' => $error];
}

// STUDENT TASKS

// Q1

function view_open_positions() {
    $rows = query_rows(
        "SELECT p.job_title, e.organization_name, p.location,
                CONCAT('$', FORMAT(p.salary_wage, 2)), p.semester_offered,
                p.number_of_openings - COUNT(a.application_id) AS openings_remaining
         FROM Positions p
         JOIN Employers e ON p.employer_id = e.employer_id
         LEFT JOIN Applications a
                ON a.position_id = p.position_id AND a.application_status = 'Hired'
         WHERE p.approval_status = 'Approved'
         GROUP BY p.position_id, p.job_title, e.organization_name, p.location,
                  p.salary_wage, p.semester_offered, p.number_of_openings
         HAVING openings_remaining > 0
         ORDER BY p.job_title");
    return table_result('Open positions',
        ['Position', 'Employer', 'Location', 'Wage', 'Semester', 'Openings left'], $rows);
}

// Q2

function search_positions() {
    $location = field('location');
    $minWage  = number_field('min_wage');
    if ($location === '' || $minWage === null) {
        return error_result('Search positions', 'Enter a location and a minimum wage.');
    }
    $rows = query_rows(
        "SELECT job_title, location, CONCAT('$', FORMAT(salary_wage, 2)), semester_offered
         FROM Positions
         WHERE approval_status = 'Approved'
           AND location LIKE ?
           AND salary_wage >= ?
         ORDER BY salary_wage DESC",
        ['%' . $location . '%', $minWage]);
    return table_result('Positions in ' . $location . ' paying $' . number_format($minWage, 2) . ' or more',
        ['Position', 'Location', 'Wage', 'Semester'], $rows);
}

// Q3

function track_applications() {
    $studentId = int_field('student_id');
    if ($studentId < 1) {
        return error_result('My applications', 'Enter a valid student ID.');
    }
    $rows = query_rows(
        "SELECT p.job_title, e.organization_name, a.application_date,
                a.application_status, a.interview_status
         FROM Applications a
         JOIN Positions p ON a.position_id = p.position_id
         JOIN Employers e ON p.employer_id = e.employer_id
         WHERE a.student_id = ?
         ORDER BY a.application_date",
        [$studentId]);
    return table_result('Applications for student ' . $studentId,
        ['Position', 'Employer', 'Applied on', 'Application status', 'Interview status'], $rows);
}

// Q4

function upcoming_interviews() {
    $studentId = int_field('student_id');
    if ($studentId < 1) {
        return error_result('Upcoming interviews', 'Enter a valid student ID.');
    }
    $rows = query_rows(
        "SELECT p.job_title, e.organization_name, e.contact_person, e.contact_info
         FROM Applications a
         JOIN Positions p ON a.position_id = p.position_id
         JOIN Employers e ON p.employer_id = e.employer_id
         WHERE a.student_id = ?
           AND a.interview_status = 'Scheduled'",
        [$studentId]);
    return table_result('Scheduled interviews for student ' . $studentId,
        ['Position', 'Employer', 'Contact person', 'Contact info'], $rows);
}

// EMPLOYER TASKS

// Q5

function update_profile() {
    $employerId = int_field('employer_id');
    $person     = field('contact_person');
    $info       = field('contact_info');
    if ($employerId < 1 || $person === '' || $info === '') {
        return error_result('Update profile', 'Fill in the employer ID, contact person and contact info.');
    }
    if (!record_exists('Employers', 'employer_id', $employerId)) {
        return error_result('Update profile', 'No employer exists with ID ' . $employerId . '.');
    }
    run_change(
        'UPDATE Employers SET contact_person = ?, contact_info = ? WHERE employer_id = ?',
        [$person, $info, $employerId]);
    return message_result('Profile updated',
        'Employer ' . $employerId . ' now lists ' . $person . ' (' . $info . ') as its contact.');
}

// Q6

function submit_position() {
    $employerId = int_field('employer_id');
    $title      = field('job_title');
    $location   = field('location');
    $wage       = number_field('salary_wage');
    $openings   = int_field('number_of_openings');
    $semester   = field('semester_offered');
    if ($employerId < 1 || $title === '' || $location === '' || $wage === null || $openings < 1 || $semester === '') {
        return error_result('Post a position', 'Fill in every field. Openings must be at least 1.');
    }
    if (!record_exists('Employers', 'employer_id', $employerId)) {
        return error_result('Post a position', 'No employer exists with ID ' . $employerId . '.');
    }
    run_change(
        'INSERT INTO Positions (employer_id, job_title, location, salary_wage, number_of_openings, semester_offered)
         VALUES (?, ?, ?, ?, ?, ?)',
        [$employerId, $title, $location, $wage, $openings, $semester]);
    $newId = db()->lastInsertId();
    return message_result('Posting submitted',
        '"' . $title . '" was saved as position ' . $newId . ' with status Pending. '
        . 'Students will see it once a coordinator approves it.');
}

// Q7

function review_applicants() {
    $employerId = int_field('employer_id');
    if ($employerId < 1) {
        return error_result('Review applicants', 'Enter a valid employer ID.');
    }
    $rows = query_rows(
        "SELECT p.job_title, s.name, s.program, s.year_of_study, s.gpa, a.application_status
         FROM Applications a
         JOIN Positions p ON a.position_id = p.position_id
         JOIN Students s ON a.student_id = s.student_id
         WHERE p.employer_id = ?
         ORDER BY s.gpa DESC",
        [$employerId]);
    return table_result('Applicants for employer ' . $employerId,
        ['Position', 'Student', 'Program', 'Year', 'GPA', 'Status'], $rows);
}

// Q8

function view_hires() {
    $employerId = int_field('employer_id');
    if ($employerId < 1) {
        return error_result('Successful hires', 'Enter a valid employer ID.');
    }
    $rows = query_rows(
        "SELECT s.name, s.program, p.job_title, p.semester_offered
         FROM Applications a
         JOIN Positions p ON a.position_id = p.position_id
         JOIN Students s ON a.student_id = s.student_id
         WHERE p.employer_id = ?
           AND a.application_status = 'Hired'",
        [$employerId]);
    return table_result('Hires for employer ' . $employerId,
        ['Student', 'Program', 'Position', 'Semester'], $rows);
}

// COORDINATOR TASKS

// Q9

function pending_positions() {
    $rows = query_rows(
        "SELECT p.position_id, p.job_title, e.organization_name, p.semester_offered
         FROM Positions p
         JOIN Employers e ON p.employer_id = e.employer_id
         WHERE p.approval_status = 'Pending'
         ORDER BY p.position_id");
    return table_result('Postings awaiting approval',
        ['Position ID', 'Position', 'Employer', 'Semester'], $rows);
}

// Q10

function decide_position() {
    $positionId    = int_field('position_id');
    $coordinatorId = int_field('coordinator_id');
    $decision      = field('decision');
    if ($positionId < 1 || $coordinatorId < 1 || !in_array($decision, ['Approved', 'Rejected'], true)) {
        return error_result('Approve or reject', 'Enter a position ID, your coordinator ID and a decision.');
    }
    $current = query_rows('SELECT approval_status FROM Positions WHERE position_id = ?', [$positionId]);
    if (count($current) === 0) {
        return error_result('Approve or reject', 'No position exists with ID ' . $positionId . '.');
    }
    if (!record_exists('Coordinators', 'coordinator_id', $coordinatorId)) {
        return error_result('Approve or reject', 'No coordinator exists with ID ' . $coordinatorId . '.');
    }
    run_change(
        'UPDATE Positions SET approval_status = ?, coordinator_id = ? WHERE position_id = ?',
        [$decision, $coordinatorId, $positionId]);
    return message_result('Decision recorded',
        'Position ' . $positionId . ' is now ' . $decision . ' (it was ' . $current[0][0] . '), '
        . 'decided by coordinator ' . $coordinatorId . '.');
}

// Q11

function work_term_progress() {
    $required = (int) REQUIRED_WORK_TERMS;
    $rows = query_rows(
        "SELECT s.student_id, s.name, s.program,
                COUNT(w.work_term_id) AS terms_completed,
                $required - COUNT(w.work_term_id) AS terms_remaining
         FROM Students s
         LEFT JOIN WorkTerms w
                ON s.student_id = w.student_id AND w.completion_status = 'Completed'
         GROUP BY s.student_id, s.name, s.program
         ORDER BY terms_completed DESC, s.name");
    return table_result('Work-term progress (' . $required . ' required)',
        ['Student ID', 'Student', 'Program', 'Completed', 'Remaining'], $rows);
}

// Q12

function unmet_requirements() {
    $required = (int) REQUIRED_WORK_TERMS;
    $rows = query_rows(
        "SELECT s.student_id, s.name, s.program, s.year_of_study
         FROM Students s
         LEFT JOIN WorkTerms w
                ON s.student_id = w.student_id AND w.completion_status = 'Completed'
         GROUP BY s.student_id, s.name, s.program, s.year_of_study
         HAVING COUNT(w.work_term_id) < $required
         ORDER BY s.name");
    return table_result('Students who have not completed ' . $required . ' work terms',
        ['Student ID', 'Student', 'Program', 'Year'], $rows);
}

// REPORTS

// Q13

function employer_participation() {
    $rows = query_rows(
        "SELECT e.organization_name, e.employer_status,
                COUNT(DISTINCT p.position_id) AS positions_posted,
                COUNT(DISTINCT CASE WHEN p.approval_status = 'Approved'
                                    THEN p.position_id END) AS positions_approved,
                COUNT(a.application_id) AS students_hired
         FROM Employers e
         LEFT JOIN Positions p ON e.employer_id = p.employer_id
         LEFT JOIN Applications a
                ON a.position_id = p.position_id AND a.application_status = 'Hired'
         GROUP BY e.employer_id, e.organization_name, e.employer_status
         ORDER BY positions_posted DESC, e.organization_name");
    return table_result('Employer participation',
        ['Employer', 'Status', 'Posted', 'Approved', 'Students hired'], $rows);
}

// Q14

function placement_rates() {
    $rows = query_rows(
        "SELECT s.program,
                COUNT(DISTINCT s.student_id) AS total_students,
                COUNT(DISTINCT a.student_id) AS students_placed,
                CONCAT(ROUND(100 * COUNT(DISTINCT a.student_id)
                                 / COUNT(DISTINCT s.student_id), 1), '%') AS placement_rate
         FROM Students s
         LEFT JOIN Applications a
                ON a.student_id = s.student_id AND a.application_status = 'Hired'
         GROUP BY s.program
         ORDER BY s.program");
    return table_result('Placement rate by program',
        ['Program', 'Students', 'Placed', 'Placement rate'], $rows);
}

// Q15

function positions_per_semester() {
    $rows = query_rows(
        "SELECT semester_offered,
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
         ORDER BY CAST(SUBSTRING_INDEX(semester_offered, ' ', -1) AS UNSIGNED),
                  FIELD(SUBSTRING_INDEX(semester_offered, ' ', 1), 'Winter', 'Summer', 'Fall')");
    return table_result('Positions per semester',
        ['Semester', 'Posted', 'Filled', 'Unfilled'], $rows);
}

// Q16

function completion_rates() {
    $rows = query_rows(
        "SELECT s.program,
                COUNT(*) AS total_work_terms,
                SUM(w.completion_status = 'Completed') AS completed_terms,
                CONCAT(ROUND(100 * SUM(w.completion_status = 'Completed') / COUNT(*), 1), '%') AS completion_rate
         FROM WorkTerms w
         JOIN Students s ON w.student_id = s.student_id
         GROUP BY s.program
         ORDER BY s.program");
    return table_result('Work-term completion rate by program',
        ['Program', 'Work terms', 'Completed', 'Completion rate'], $rows);
}


$handlers = [
    'view_open_positions', 'search_positions', 'track_applications', 'upcoming_interviews',
    'update_profile', 'submit_position', 'review_applicants', 'view_hires',
    'pending_positions', 'decide_position', 'work_term_progress', 'unmet_requirements',
    'employer_participation', 'placement_rates', 'positions_per_semester', 'completion_rates',
];

$action = field('action');

if ($_SERVER['REQUEST_METHOD'] !== 'POST' || !in_array($action, $handlers, true)) {
    http_response_code(400);
    $result = error_result('Request not recognized', 'Start from the home page and use one of the forms.');
} else {
    try {
        $result = $action();
    } catch (PDOException $e) {
        error_log('Work-Term Desk database error: ' . $e->getMessage());
        http_response_code(500);
        $detail = DEBUG
            ? $e->getMessage()
            : 'Something went wrong talking to the database. Please try again.';
        $result = error_result('Database error', $detail);
    }
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title><?= h($result['title']) ?> - Work-Term Desk</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Newsreader:wght@500;600&family=Public+Sans:wght@400;500;600&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="style.css">
</head>
<body class="results-page">

  <aside class="sidebar">
    <h1 class="brand">Work-Term Desk</h1>
    <p class="brand-sub">Co-op placements, from posting to completion</p>
    <nav aria-label="Sections">
      <a href="index.html#students">Students</a>
      <a href="index.html#employers">Employers</a>
      <a href="index.html#coordinators">Coordinators</a>
      <a href="index.html#reports">Reports</a>
    </nav>
  </aside>

  <main class="content">
    <h2><?= h($result['title']) ?></h2>

    <?php if ($result['error'] !== ''): ?>
      <p class="alert alert-error" role="alert"><?= h($result['error']) ?></p>

    <?php elseif ($result['message'] !== ''): ?>
      <p class="alert alert-ok"><?= h($result['message']) ?></p>

    <?php elseif (count($result['rows']) === 0): ?>
      <p class="empty">No matching records. Try different search values.</p>

    <?php else: ?>
      <div class="table-wrap">
        <table>
          <thead>
            <tr>
              <?php foreach ($result['columns'] as $column): ?>
                <th scope="col"><?= h($column) ?></th>
              <?php endforeach; ?>
            </tr>
          </thead>
          <tbody>
            <?php foreach ($result['rows'] as $row): ?>
              <tr>
                <?php foreach ($row as $cell): ?>
                  <td><?= h($cell) ?></td>
                <?php endforeach; ?>
              </tr>
            <?php endforeach; ?>
          </tbody>
        </table>
      </div>
    <?php endif; ?>

    <p class="back"><a href="index.html">Back to all tasks</a></p>
  </main>
</body>
</html>