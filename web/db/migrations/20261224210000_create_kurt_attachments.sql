-- up
CREATE TABLE kurt_attachments (
  id INTEGER PRIMARY KEY,
  record_type TEXT NOT NULL,
  record_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  key TEXT NOT NULL,
  filename TEXT NOT NULL,
  content_type TEXT NOT NULL,
  byte_size INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);
CREATE UNIQUE INDEX kurt_attachments_key ON kurt_attachments (key);
CREATE INDEX kurt_attachments_record ON kurt_attachments (record_type, record_id, name);

-- down
DROP TABLE kurt_attachments;
