-- 1) Channels
CREATE TABLE channels (
  id          TEXT        PRIMARY KEY,
  name        TEXT        NOT NULL,
  description TEXT,
  metadata    JSONB,
  created_at  TIMESTAMPTZ DEFAULT now()
);

-- 2) Series
CREATE TABLE series (
  id           SERIAL      PRIMARY KEY,
  slug         TEXT UNIQUE NOT NULL,
  title        TEXT        NOT NULL,
  description  TEXT,
  metadata     JSONB,
  min_slots    INT DEFAULT 1,
  max_slots    INT DEFAULT 5,
  priority     INT DEFAULT 0,
  created_at   TIMESTAMPTZ DEFAULT now()
);

-- 3) Episodes
CREATE TABLE episodes (
  id           SERIAL      PRIMARY KEY,
  series_id    INT         NOT NULL REFERENCES series(id),
  title        TEXT        NOT NULL,
  type         TEXT        NOT NULL CHECK(type IN ('live','vod','ad')),
  duration     INT         NOT NULL,
  video_url    TEXT        NOT NULL,
  created_at   TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX idx_episodes_series ON episodes(series_id);

-- 4) Schedule
CREATE TABLE schedule (
  id           SERIAL      PRIMARY KEY,
  channel_id   TEXT        NOT NULL REFERENCES channels(id),
  episode_id   INT         NOT NULL REFERENCES episodes(id),
  air_date     DATE        NOT NULL,
  start_time   TIME        NOT NULL,
  created_at   TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX idx_schedule_now ON schedule(channel_id, air_date, start_time);

-- 5) Channel–Series eligibility
CREATE TABLE channel_series (
  channel_id   TEXT        NOT NULL REFERENCES channels(id),
  series_id    INT         NOT NULL REFERENCES series(id),
  PRIMARY KEY (channel_id, series_id)
);

-- 6) Periods (4 mirrored 6-hour blocks)
CREATE TABLE periods (
  id           SERIAL      PRIMARY KEY,
  name         TEXT  UNIQUE NOT NULL,
  start_time   TIME        NOT NULL,
  end_time     TIME        NOT NULL,
  mirror_of    INT         REFERENCES periods(id)
);

-- 7) Slot templates (slot_number = episode count)
CREATE TABLE slot_templates (
  id            SERIAL      PRIMARY KEY,
  channel_id    TEXT        NOT NULL REFERENCES channels(id),
  period_id     INT         NOT NULL REFERENCES periods(id),
  slot_number   INT         NOT NULL,        -- number of episodes to air
  -- no per-slot ad JSON here; ads come from ad_slots
  created_at    TIMESTAMPTZ DEFAULT now()
);

-- 8) Ad slots (fixed breaks per channel & period)
CREATE TABLE ad_slots (
  id           SERIAL      PRIMARY KEY,
  channel_id   TEXT        NOT NULL REFERENCES channels(id),
  period_id    INT         NOT NULL REFERENCES periods(id),
  offset       INT         NOT NULL,  -- seconds from period start
  duration     INT         NOT NULL   -- seconds
);

