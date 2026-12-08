# Instructions

- phpMyAdmin / MySQL admin login:	username root, blank password (XAMPP default)
- Website database user:	workterm_app
- Website database password:	CP3520
- Database name:	workterm_db
- Host / Port:	127.0.0.1 / 3306
- Website login:	None (no sign-in required)

## Steps

- Unzip WorkTermDesk.zip and copy the WorkTermDesk folder to C:\xampp\htdocs\.
- Open the XAMPP Control Panel and start Apache and MySQL.
- Go to http://localhost/phpmyadmin and sign in with username root and a blank password (the XAMPP default).
- Click Import and import sql/ProjectDDL.sql. This creates the database workterm_db and its sample data.
- Click Import again and import sql/WebAppSetup.sql. This creates the website's database user.
- Open http://localhost/WorkTermDesk/index.html.
