-- up
ALTER TABLE users ADD COLUMN bio TEXT NOT NULL DEFAULT '';
CREATE TABLE pins (
  id INTEGER PRIMARY KEY,
  username TEXT NOT NULL,
  project_id INTEGER NOT NULL,
  UNIQUE(username, project_id)
);
CREATE TABLE claps (
  id INTEGER PRIMARY KEY,
  project_id INTEGER NOT NULL,
  username TEXT NOT NULL,
  amount INTEGER NOT NULL,
  UNIQUE(project_id, username)
);
CREATE TABLE events (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  project_id INTEGER NOT NULL,
  username TEXT NOT NULL,
  kind TEXT NOT NULL,
  detail TEXT NOT NULL,
  amount INTEGER NOT NULL,
  title TEXT NOT NULL,
  target TEXT NOT NULL,
  at INTEGER NOT NULL
);
CREATE INDEX claps_username ON claps(username);
CREATE INDEX events_project ON events(project_id);
CREATE INDEX events_username ON events(username, at);

-- down
DROP TABLE events;
DROP TABLE claps;
DROP TABLE pins;
ALTER TABLE users DROP COLUMN bio;
