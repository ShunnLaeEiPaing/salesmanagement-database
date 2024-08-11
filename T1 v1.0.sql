DO $$
DECLARE
    row_count integer;
BEGIN
    SELECT COUNT(*) INTO row_count FROM sale_order
    WHERE status = 'COMPLETED';
    RAISE NOTICE 'Row count before T2: %', row_count;

    PERFORM pg_sleep(10);

    SELECT COUNT(*) INTO row_count FROM sale_order
    WHERE status = 'COMPLETED';
    RAISE NOTICE 'Row count after T2: %', row_count;
END;
$$;