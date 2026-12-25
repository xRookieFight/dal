-- up
ALTER TABLE projects ADD COLUMN parent_id INTEGER NOT NULL DEFAULT 0;
ALTER TABLE projects ADD COLUMN expires INTEGER NOT NULL DEFAULT 0;
ALTER TABLE tickets ADD COLUMN source INTEGER NOT NULL DEFAULT 0;
CREATE INDEX projects_parent ON projects(parent_id);

-- down
DROP INDEX projects_parent;
ALTER TABLE tickets DROP COLUMN source;
ALTER TABLE projects DROP COLUMN expires;
ALTER TABLE projects DROP COLUMN parent_id;
