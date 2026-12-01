-- Rename legacy Hibernate indexes in place. If schema update already created the
-- named equivalent, remove only the redundant legacy index.
PREPARE resolve_unique_index_ddl FROM '
    SELECT CASE
        WHEN COUNT(*) = 2 THEN CONCAT(''ALTER TABLE '', @uk_table, '' DROP INDEX '', @uk_legacy)
        WHEN COUNT(*) = 1 AND MAX(INDEX_NAME) = @uk_legacy
            THEN CONCAT(''ALTER TABLE '', @uk_table, '' RENAME INDEX '', @uk_legacy, '' TO '', @uk_name)
        ELSE ''DO 0''
    END INTO @uk_ddl
    FROM (
        SELECT INDEX_NAME
        FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = @uk_table
          AND NON_UNIQUE = 0
          AND INDEX_NAME IN (@uk_legacy, @uk_name)
        GROUP BY INDEX_NAME
        HAVING COUNT(*) = 1 AND MAX(COLUMN_NAME) = @uk_column AND MAX(SUB_PART) IS NULL
    ) AS matching_indexes
';

SET @uk_table = 'categories', @uk_column = 'slug',
    @uk_legacy = 'UKoul14ho7bctbefv8jywp5v3i2', @uk_name = 'uk_categories_slug';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'commission_records', @uk_column = 'order_item_id',
    @uk_legacy = 'UK2bwvjiuapa0ngqp9sgam5aao7', @uk_name = 'uk_commission_records_order_item_id';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'import_receipts', @uk_column = 'receipt_code',
    @uk_legacy = 'UK2f6fmwwu1waaurc1q2cgb5l0x', @uk_name = 'uk_import_receipts_receipt_code';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'orders', @uk_column = 'idempotency_key',
    @uk_legacy = 'UKd1kkvl4hi9hp3peub1umk2xeo', @uk_name = 'uk_orders_idempotency_key';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'payments', @uk_column = 'order_id',
    @uk_legacy = 'UK8vo36cen604as7etdfwmyjsxt', @uk_name = 'uk_payments_order_id';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'payments', @uk_column = 'gateway_order_id',
    @uk_legacy = 'UKgrfb2kjby0oupff0201igvd8e', @uk_name = 'uk_payments_gateway_order_id';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'permissions', @uk_column = 'name',
    @uk_legacy = 'UKpnvtwliis6p05pn6i3ndjrqt2', @uk_name = 'uk_permissions_name';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'roles', @uk_column = 'name',
    @uk_legacy = 'UKofx66keruapi6vyqpv6f2or37', @uk_name = 'uk_roles_name';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'shops', @uk_column = 'seller_id',
    @uk_legacy = 'UK9v5nt3qwk4ipqd7ft2so9jxn8', @uk_name = 'uk_shops_seller_id';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'specific_products', @uk_column = 'sku',
    @uk_legacy = 'UKn7voy4am5hg77hscq94ncq8ru', @uk_name = 'uk_specific_products_sku';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'specification_types', @uk_column = 'name',
    @uk_legacy = 'UKp6bkyfbyfd3fmmcliv2v3p8pd', @uk_name = 'uk_specification_types_name';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

SET @uk_table = 'users', @uk_column = 'email',
    @uk_legacy = 'UK6dotkott2kjsp8vw4d0m25fb7', @uk_name = 'uk_users_email';
EXECUTE resolve_unique_index_ddl;
PREPARE change_unique_index FROM @uk_ddl;
EXECUTE change_unique_index;
DEALLOCATE PREPARE change_unique_index;

DEALLOCATE PREPARE resolve_unique_index_ddl;
SET @uk_table = NULL, @uk_column = NULL, @uk_legacy = NULL, @uk_name = NULL, @uk_ddl = NULL;
