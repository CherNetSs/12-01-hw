BEGIN;

CREATE TABLE positions (
    position_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE CHECK (btrim(name) <> '')
);

CREATE TABLE department_types (
    department_type_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE CHECK (btrim(name) <> '')
);

CREATE TABLE branches (
    branch_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    address text NOT NULL UNIQUE CHECK (btrim(address) <> '')
);

CREATE TABLE departments (
    department_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL CHECK (btrim(name) <> ''),
    department_type_id integer NOT NULL REFERENCES department_types (department_type_id),
    branch_id integer NOT NULL REFERENCES branches (branch_id),
    UNIQUE (branch_id, name)
);

CREATE TABLE employees (
    employee_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name text NOT NULL CHECK (btrim(full_name) <> ''),
    salary numeric(12,2) NOT NULL CHECK (salary >= 0),
    hire_date date NOT NULL,
    position_id integer NOT NULL REFERENCES positions (position_id),
    department_id integer NOT NULL REFERENCES departments (department_id)
);

CREATE TABLE projects (
    project_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE CHECK (btrim(name) <> '')
);

CREATE TABLE employee_projects (
    employee_id integer NOT NULL REFERENCES employees (employee_id),
    project_id integer NOT NULL REFERENCES projects (project_id),
    PRIMARY KEY (employee_id, project_id)
);

COMMIT;
