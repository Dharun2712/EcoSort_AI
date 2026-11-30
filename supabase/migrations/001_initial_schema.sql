-- =============================================================================
-- EcoSort AI — Initial Database Schema & RLS Policies
-- =============================================================================

-- Enable pgcrypto / uuid-ossp extension for UUID generation
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- -----------------------------------------------------------------------------
-- 1. PROFILES TABLE (linked to auth.users)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL,
    email TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Trigger to create profile automatically on auth.users insert
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, full_name, email, created_at)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'EcoSort User'),
        NEW.email,
        timezone('utc'::text, now())
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- -----------------------------------------------------------------------------
-- 2. MACHINES TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.machines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    machine_code TEXT NOT NULL UNIQUE,
    machine_name TEXT NOT NULL,
    location TEXT,
    connection_status TEXT NOT NULL DEFAULT 'offline' CHECK (connection_status IN ('online', 'offline', 'error')),
    last_seen TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_machines_code ON public.machines(machine_code);

-- -----------------------------------------------------------------------------
-- 3. WASTE_RECORDS TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.waste_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    machine_id UUID NOT NULL REFERENCES public.machines(id) ON DELETE CASCADE,
    waste_category TEXT NOT NULL CHECK (waste_category IN ('metal', 'plastic', 'paper', 'organic')),
    quantity INT NOT NULL DEFAULT 1,
    detected_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    classification_status TEXT CHECK (classification_status IN ('success', 'failed', 'pending')),
    item_description TEXT
);

CREATE INDEX IF NOT EXISTS idx_waste_records_machine ON public.waste_records(machine_id);
CREATE INDEX IF NOT EXISTS idx_waste_records_category ON public.waste_records(waste_category);
CREATE INDEX IF NOT EXISTS idx_waste_records_detected ON public.waste_records(detected_at DESC);

-- -----------------------------------------------------------------------------
-- 4. BIN_STATUS TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.bin_status (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    machine_id UUID NOT NULL REFERENCES public.machines(id) ON DELETE CASCADE,
    waste_category TEXT NOT NULL CHECK (waste_category IN ('metal', 'plastic', 'paper', 'organic')),
    fill_percentage INT NOT NULL DEFAULT 0 CHECK (fill_percentage >= 0 AND fill_percentage <= 100),
    bin_status TEXT NOT NULL DEFAULT 'normal' CHECK (bin_status IN ('normal', 'almost_full', 'full')),
    last_emptied_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    CONSTRAINT unique_machine_category_bin UNIQUE (machine_id, waste_category)
);

CREATE INDEX IF NOT EXISTS idx_bin_status_machine ON public.bin_status(machine_id);

-- -----------------------------------------------------------------------------
-- 5. SENSOR_LOGS TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.sensor_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    machine_id UUID NOT NULL REFERENCES public.machines(id) ON DELETE CASCADE,
    sensor_type TEXT NOT NULL,
    sensor_value NUMERIC,
    sensor_status TEXT,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_sensor_logs_machine ON public.sensor_logs(machine_id);
CREATE INDEX IF NOT EXISTS idx_sensor_logs_recorded ON public.sensor_logs(recorded_at DESC);

-- -----------------------------------------------------------------------------
-- 6. SORTING_LOGS TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.sorting_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    machine_id UUID NOT NULL REFERENCES public.machines(id) ON DELETE CASCADE,
    detected_category TEXT NOT NULL,
    sorting_result TEXT NOT NULL CHECK (sorting_result IN ('success', 'failed')),
    item_description TEXT,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_sorting_logs_machine ON public.sorting_logs(machine_id);
CREATE INDEX IF NOT EXISTS idx_sorting_logs_recorded ON public.sorting_logs(recorded_at DESC);

-- -----------------------------------------------------------------------------
-- 7. NOTIFICATIONS TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    notification_type TEXT NOT NULL CHECK (notification_type IN ('bin_alert', 'machine_offline', 'sorting_activity', 'system')),
    is_read BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_created ON public.notifications(created_at DESC);

-- -----------------------------------------------------------------------------
-- 8. COLLECTION_RECORDS TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.collection_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    machine_id UUID NOT NULL REFERENCES public.machines(id) ON DELETE CASCADE,
    waste_category TEXT NOT NULL CHECK (waste_category IN ('metal', 'plastic', 'paper', 'organic')),
    quantity INT NOT NULL DEFAULT 1,
    collection_date TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_collection_records_date ON public.collection_records(collection_date DESC);

-- =============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.machines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.waste_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bin_status ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sensor_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sorting_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collection_records ENABLE ROW LEVEL SECURITY;

-- Profiles: Users can view and update their own profile
CREATE POLICY "Users can view own profile"
    ON public.profiles FOR SELECT
    USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
    ON public.profiles FOR UPDATE
    USING (auth.uid() = id);

-- Machines: Authenticated users can view machines
CREATE POLICY "Authenticated users can view machines"
    ON public.machines FOR SELECT
    TO authenticated
    USING (true);

-- Waste Records: Authenticated users can read waste records
CREATE POLICY "Authenticated users can view waste records"
    ON public.waste_records FOR SELECT
    TO authenticated
    USING (true);

-- Bin Status: Authenticated users can view and update bin status (e.g. mark emptied)
CREATE POLICY "Authenticated users can view bin status"
    ON public.bin_status FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY "Authenticated users can update bin status"
    ON public.bin_status FOR UPDATE
    TO authenticated
    USING (true);

-- Sensor and Sorting Logs: Authenticated users can view logs
CREATE POLICY "Authenticated users can view sensor logs"
    ON public.sensor_logs FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY "Authenticated users can view sorting logs"
    ON public.sorting_logs FOR SELECT
    TO authenticated
    USING (true);

-- Notifications: Users can view and update their own notifications
CREATE POLICY "Users can view own notifications"
    ON public.notifications FOR SELECT
    TO authenticated
    USING (user_id IS NULL OR user_id = auth.uid());

CREATE POLICY "Users can update own notifications"
    ON public.notifications FOR UPDATE
    TO authenticated
    USING (user_id IS NULL OR user_id = auth.uid());

-- Collection Records: Authenticated users can view
CREATE POLICY "Authenticated users can view collection records"
    ON public.collection_records FOR SELECT
    TO authenticated
    USING (true);

-- =============================================================================
-- REALTIME REPLICATION CONFIGURATION
-- =============================================================================

-- Add relevant tables to the supabase_realtime publication
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE public.machines;
        ALTER PUBLICATION supabase_realtime ADD TABLE public.bin_status;
        ALTER PUBLICATION supabase_realtime ADD TABLE public.waste_records;
        ALTER PUBLICATION supabase_realtime ADD TABLE public.sorting_logs;
        ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
    END IF;
EXCEPTION
    WHEN duplicate_object THEN NULL;
END $$;
