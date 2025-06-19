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
  min_slots    INT     DEFAULT 1,   -- lowest slot_number eligible
  max_slots    INT     DEFAULT 5,   -- highest slot_number eligible
  priority     INT     DEFAULT 0,   -- higher = scheduled first when constrained
  created_at   TIMESTAMPTZ DEFAULT now()
);

-- 3) Seasons
CREATE TABLE seasons (
  id             SERIAL    PRIMARY KEY,
  series_id      INT       NOT NULL REFERENCES series(id),
  season_number  INT       NOT NULL,
  title          TEXT,
  metadata       JSONB,
  air_quarter    TEXT,               -- e.g. 'Q1','Q2','Q3','Q4'
  created_at     TIMESTAMPTZ DEFAULT now(),
  UNIQUE(series_id, season_number)
);

-- 4) Episodes (now tied to seasons)
CREATE TABLE episodes (
  id           SERIAL      PRIMARY KEY,
  season_id    INT         NOT NULL REFERENCES seasons(id),
  title        TEXT        NOT NULL,
  type         TEXT        NOT NULL CHECK(type IN ('live','vod','ad')),
  duration     INT         NOT NULL,       -- seconds
  video_url    TEXT        NOT NULL,
  created_at   TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX idx_episodes_season ON episodes(season_id);

-- 5) Schedule (airings)
CREATE TABLE schedule (
  id           SERIAL      PRIMARY KEY,
  channel_id   TEXT        NOT NULL REFERENCES channels(id),
  episode_id   INT         NOT NULL REFERENCES episodes(id),
  air_date     DATE        NOT NULL,
  start_time   TIME        NOT NULL,
  created_at   TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX idx_schedule_now ON schedule(channel_id, air_date, start_time);

-- 6) Channel–Series eligibility
CREATE TABLE channel_series (
  channel_id   TEXT        NOT NULL REFERENCES channels(id),
  series_id    INT         NOT NULL REFERENCES series(id),
  PRIMARY KEY (channel_id, series_id)
);

-- 7) Periods (4 mirrored 6-hour blocks)
CREATE TABLE periods (
  id           SERIAL      PRIMARY KEY,
  name         TEXT  UNIQUE NOT NULL,     -- 'Morning', 'Afternoon', etc.
  start_time   TIME        NOT NULL,
  end_time     TIME        NOT NULL,
  mirror_of    INT         REFERENCES periods(id),
  created_at   TIMESTAMPTZ DEFAULT now()
);

-- 8) Slot templates (slot_number = episode count)
CREATE TABLE slot_templates (
  id            SERIAL      PRIMARY KEY,
  channel_id    TEXT        NOT NULL REFERENCES channels(id),
  period_id     INT         NOT NULL REFERENCES periods(id),
  slot_number   INT         NOT NULL,     -- how many episodes to air
  created_at    TIMESTAMPTZ DEFAULT now()
);

-- 9) Ad slots (fixed breaks per channel & period)
CREATE TABLE ad_slots (
  id           SERIAL      PRIMARY KEY,
  channel_id   TEXT        NOT NULL REFERENCES channels(id),
  period_id    INT         NOT NULL REFERENCES periods(id),
  offset       INT         NOT NULL,      -- seconds from period start
  duration     INT         NOT NULL,      -- seconds of ad break
  created_at   TIMESTAMPTZ DEFAULT now()
);

