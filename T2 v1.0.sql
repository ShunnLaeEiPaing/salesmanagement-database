BEGIN TRANSACTION;

-- T2: Insert a new sale order with status 'pending'
INSERT INTO sale_order (member_id, order_datetime, status)
VALUES (4, '2024-04-30 02:49:12.18317', 'COMPLETED');

-- T2: Commit transaction
COMMIT;