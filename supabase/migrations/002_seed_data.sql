-- =============================================================================
-- EcoSort AI — Demo Seed Data
-- =============================================================================

-- Insert initial machine ECO-001
INSERT INTO public.machines (id, machine_code, machine_name, location, connection_status, last_seen, created_at)
VALUES (
    'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11',
    'ECO-001',
    'Machine ECO-001',
    'College Campus · Block A',
    'online',
    now() - interval '2 minutes',
    now() - interval '30 days'
)
ON CONFLICT (machine_code) DO UPDATE
SET connection_status = 'online', last_seen = now();

-- Insert initial bin statuses for ECO-001
INSERT INTO public.bin_status (id, machine_id, waste_category, fill_percentage, bin_status, last_emptied_at, updated_at)
VALUES
    ('b0eebc99-9c0b-4ef8-bb6d-6bb9bd380b01', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'metal', 42, 'normal', now() - interval '26 hours', now()),
    ('b0eebc99-9c0b-4ef8-bb6d-6bb9bd380b02', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'plastic', 82, 'almost_full', now() - interval '12 hours', now()),
    ('b0eebc99-9c0b-4ef8-bb6d-6bb9bd380b03', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'paper', 58, 'normal', now() - interval '28 hours', now()),
    ('b0eebc99-9c0b-4ef8-bb6d-6bb9bd380b04', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'organic', 94, 'full', now() - interval '2 days', now())
ON CONFLICT (machine_id, waste_category) DO UPDATE
SET fill_percentage = EXCLUDED.fill_percentage,
    bin_status = EXCLUDED.bin_status,
    updated_at = now();

-- Insert initial sorting logs
INSERT INTO public.sorting_logs (machine_id, detected_category, sorting_result, item_description, recorded_at)
VALUES
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'plastic', 'success', 'Plastic Sorted', now() - interval '10 minutes'),
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'metal', 'success', 'Metal Sorted', now() - interval '13 minutes'),
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'organic', 'failed', 'Organic Jam Retry', now() - interval '21 minutes');

-- Insert initial waste records
INSERT INTO public.waste_records (machine_id, waste_category, quantity, detected_at, classification_status, item_description)
VALUES
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'plastic', 1, now() - interval '10 minutes', 'success', 'PET Water Bottle'),
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'metal', 1, now() - interval '13 minutes', 'success', 'Aluminium Soda Can'),
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'organic', 1, now() - interval '21 minutes', 'failed', 'Banana Peel'),
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'paper', 2, now() - interval '35 minutes', 'success', 'Printed Office Paper'),
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'plastic', 1, now() - interval '52 minutes', 'success', 'Polypropylene Cup'),
    ('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'metal', 1, now() - interval '1 hour 15 minutes', 'success', 'Tin Food Can');
