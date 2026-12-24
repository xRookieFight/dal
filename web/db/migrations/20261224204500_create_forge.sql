-- up
CREATE TABLE credentials (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT NOT NULL,
  name TEXT NOT NULL,
  digest TEXT NOT NULL UNIQUE,
  expires INTEGER NOT NULL DEFAULT 0,
  used INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE projects (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  owner TEXT NOT NULL,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  hidden BOOLEAN NOT NULL DEFAULT 0,
  unlocked BOOLEAN NOT NULL DEFAULT 0,
  UNIQUE(owner, name)
);
CREATE TABLE memberships (
  id INTEGER PRIMARY KEY,
  project_id INTEGER NOT NULL,
  username TEXT NOT NULL,
  access TEXT NOT NULL,
  UNIQUE(project_id, username)
);
CREATE TABLE tickets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  project_id INTEGER NOT NULL,
  number INTEGER NOT NULL,
  author TEXT NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  labels TEXT NOT NULL DEFAULT '',
  target TEXT NOT NULL DEFAULT '',
  state TEXT NOT NULL DEFAULT 'open',
  UNIQUE(project_id, number)
);
CREATE TABLE revisions (
  id INTEGER PRIMARY KEY,
  ticket_id INTEGER NOT NULL,
  version INTEGER NOT NULL,
  base TEXT NOT NULL,
  tip TEXT NOT NULL,
  changes TEXT NOT NULL,
  UNIQUE(ticket_id, version)
);
CREATE TABLE notes (
  id INTEGER PRIMARY KEY,
  ticket_id INTEGER NOT NULL,
  author TEXT NOT NULL,
  version INTEGER NOT NULL,
  verdict TEXT NOT NULL,
  path TEXT NOT NULL,
  line INTEGER NOT NULL,
  body TEXT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX notes_ticket ON notes(ticket_id);

-- down
DROP TABLE notes;
DROP TABLE revisions;
DROP TABLE tickets;
DROP TABLE memberships;
DROP TABLE projects;
DROP TABLE credentials;
