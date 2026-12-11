
-- ============================================================================
-- RideWise Chat System Expansion: Realtime Participants & Presence
-- ============================================================================

-- 1. Enable Realtime for chat_participants
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'chat_participants'
  ) THEN
    ALTER PUBLICATION supabase_realtime
    ADD TABLE public.chat_participants;
  END IF;
END;
$$;

-- 2. Set replica identity to FULL
ALTER TABLE public.chat_participants REPLICA IDENTITY FULL;

-- 3. Add last_seen_at column to profiles
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS last_seen_at TIMESTAMPTZ;

-- 4. Create Presence Heartbeat RPC
CREATE OR REPLACE FUNCTION public.update_user_presence()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  UPDATE public.profiles
  SET last_seen_at = NOW()
  WHERE id = auth.uid();
END;
$$;

-- 5. Grant permission to authenticated users
GRANT EXECUTE ON FUNCTION public.update_user_presence()
TO authenticated;

-- 6. Enable Realtime for profiles
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'profiles'
  ) THEN
    ALTER PUBLICATION supabase_realtime
    ADD TABLE public.profiles;
  END IF;
END;
$$;

-- ============================================================================
-- END OF RIDEWISE MIGRATION
-- ============================================================================
