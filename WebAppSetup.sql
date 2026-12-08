CREATE USER IF NOT EXISTS 'workterm_app'@'localhost' IDENTIFIED BY 'CP3520';

GRANT SELECT, INSERT, UPDATE ON workterm_db.* TO 'workterm_app'@'localhost';

FLUSH PRIVILEGES;

SHOW GRANTS FOR 'workterm_app'@'localhost';