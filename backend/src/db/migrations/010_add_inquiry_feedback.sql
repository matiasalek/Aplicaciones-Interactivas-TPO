ALTER TABLE inquiries
  ADD COLUMN feedback text;

ALTER TABLE inquiries
  ADD CONSTRAINT inquiries_feedback_check
  CHECK (
    feedback IS NULL
    OR (btrim(feedback) <> '' AND char_length(feedback) <= 2000)
  );
