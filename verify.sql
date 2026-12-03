\set ON_ERROR_STOP on
\pset pager off

SELECT current_database() AS database, current_setting('server_version') AS postgresql;

SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
ORDER BY table_name;

SELECT conrelid::regclass AS table_name, conname, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
ORDER BY conrelid::regclass::text, conname;

BEGIN;

DO $$
DECLARE
    position integer;
    department_type integer;
    branch integer;
    department integer;
    employee integer;
    second_employee integer;
    project integer;
    second_project integer;
BEGIN
    IF (SELECT count(*) FROM information_schema.tables
        WHERE table_schema = 'public' AND table_type = 'BASE TABLE') <> 7
       OR (SELECT count(*) FROM pg_constraint
           WHERE connamespace = 'public'::regnamespace AND contype = 'p') <> 7
       OR (SELECT count(*) FROM pg_constraint
           WHERE connamespace = 'public'::regnamespace AND contype = 'f') <> 6 THEN
        RAISE EXCEPTION 'Unexpected number of tables, primary keys or foreign keys';
    END IF;

    INSERT INTO positions (name) VALUES ('Test position') RETURNING position_id INTO position;
    INSERT INTO department_types (name) VALUES ('Test department type') RETURNING department_type_id INTO department_type;
    INSERT INTO branches (address) VALUES ('Test branch') RETURNING branch_id INTO branch;
    INSERT INTO departments (name, department_type_id, branch_id)
    VALUES ('Test department', department_type, branch) RETURNING department_id INTO department;
    INSERT INTO employees (full_name, salary, hire_date, position_id, department_id)
    VALUES ('Test employee one', 100.25, DATE '2024-01-01', position, department) RETURNING employee_id INTO employee;
    INSERT INTO employees (full_name, salary, hire_date, position_id, department_id)
    VALUES ('Test employee two', 101.50, DATE '2024-01-02', position, department) RETURNING employee_id INTO second_employee;
    INSERT INTO projects (name) VALUES ('Test project one') RETURNING project_id INTO project;
    INSERT INTO projects (name) VALUES ('Test project two') RETURNING project_id INTO second_project;
    INSERT INTO employee_projects VALUES (employee, project), (second_employee, project), (employee, second_project);

    IF (SELECT count(*) FROM employee_projects WHERE employee_id = employee) <> 2
       OR (SELECT count(*) FROM employee_projects WHERE project_id = project) <> 2 THEN
        RAISE EXCEPTION 'Many-to-many relationship check failed';
    END IF;

    BEGIN
        INSERT INTO employee_projects VALUES (employee, project);
        RAISE EXCEPTION 'Duplicate assignment accepted';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'OK: duplicate assignment rejected';
    END;

    BEGIN
        INSERT INTO employee_projects VALUES (employee, -1);
        RAISE EXCEPTION 'Unknown project accepted';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'OK: missing project rejected';
    END;

    BEGIN
        INSERT INTO employees (full_name, salary, hire_date, position_id, department_id)
        VALUES ('Test employee three', -1, DATE '2024-01-03', position, department);
        RAISE EXCEPTION 'Negative salary accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: negative salary rejected';
    END;

    RAISE NOTICE 'OK: 7 tables, 7 primary keys, 6 foreign keys, many-to-many links';
END;
$$;

ROLLBACK;

SELECT (SELECT count(*) FROM employees) AS employees,
       (SELECT count(*) FROM employee_projects) AS assignments;
