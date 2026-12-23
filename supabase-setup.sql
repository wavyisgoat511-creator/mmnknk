-- MORNING MUSIC - SUPABASE DEMO DATABASE
-- IMPORTANT: Run in Supabase SQL Editor using the postgres database role.
-- These policies intentionally allow anonymous public read/write access.
-- DEMO ONLY. Not suitable for private/production data.

-- 1) Schema access. This statement still requires a database owner/admin role.
GRANT USAGE, CREATE ON SCHEMA public TO postgres;
GRANT USAGE ON SCHEMA public TO anon, authenticated;

-- 2) Tables
CREATE TABLE IF NOT EXISTS public.requests (
  id text PRIMARY KEY,
  data jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.state (
  id integer PRIMARY KEY,
  data jsonb NOT NULL DEFAULT '{}'::jsonb
);

-- 3) Initial shared player state
INSERT INTO public.state (id, data)
VALUES (1, '{"open":true,"q":[],"now":null,"play":false,"sec":0,"dur":0}'::jsonb)
ON CONFLICT (id) DO NOTHING;

-- 4) RLS and table grants
ALTER TABLE public.requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.state ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.requests TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.state TO anon, authenticated;

-- 5) Public demo policies (any visitor can read/change/delete data)
DROP POLICY IF EXISTS "demo public access requests" ON public.requests;
CREATE POLICY "demo public access requests"
ON public.requests FOR ALL TO anon, authenticated
USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "demo public access state" ON public.state;
CREATE POLICY "demo public access state"
ON public.state FOR ALL TO anon, authenticated
USING (true) WITH CHECK (true);

-- 6) Realtime publication (safe to rerun)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname='supabase_realtime' AND schemaname='public' AND tablename='requests'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.requests;
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname='supabase_realtime' AND schemaname='public' AND tablename='state'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.state;
  END IF;
END $$;

-- 7) Verify tables and initial state row
SELECT 'requests' AS item, count(*)::bigint AS rows FROM public.requests
UNION ALL
SELECT 'state', count(*)::bigint FROM public.state;

SELECT id, data FROM public.state WHERE id=1;
