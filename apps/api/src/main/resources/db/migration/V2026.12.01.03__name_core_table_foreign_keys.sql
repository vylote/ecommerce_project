-- Keep the old foreign key active until its named replacement is in place.
-- Reuse the UNIQUE indexes for payments.order_id and shops.seller_id.


PREPARE resolve_core_fk_index FROM '
    SELECT CASE
        WHEN COUNT(*) = 2 THEN CONCAT(''ALTER TABLE '', @fk_table, '' DROP INDEX '', @fk_old_index)
        WHEN COUNT(*) = 1 AND MAX(INDEX_NAME) = @fk_old_index
            THEN CONCAT(''ALTER TABLE '', @fk_table, '' RENAME INDEX '', @fk_old_index, '' TO '', @fk_index)
        ELSE ''DO 0''
    END INTO @fk_index_ddl
    FROM (
        SELECT INDEX_NAME
        FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = @fk_table
          AND NON_UNIQUE = 1 AND IS_VISIBLE = ''YES''
          AND INDEX_NAME IN (@fk_old_index, @fk_index)
        GROUP BY INDEX_NAME
        HAVING COUNT(*) = 1 AND MAX(COLUMN_NAME) = @fk_column AND MAX(SUB_PART) IS NULL
    ) AS matching_indexes
';

PREPARE resolve_core_fk FROM '
    SELECT
        IF(COALESCE(SUM(CONSTRAINT_NAME = @fk_name), 0) = 0,
            CONCAT(''ALTER TABLE '', @fk_table, '' ADD CONSTRAINT '', @fk_name,
                '' FOREIGN KEY ('', @fk_column, '') REFERENCES '', @fk_parent, '' (id)''),
            ''DO 0''),
        IF(COALESCE(SUM(CONSTRAINT_NAME = @fk_legacy), 0) > 0,
            CONCAT(''ALTER TABLE '', @fk_table, '' DROP FOREIGN KEY '', @fk_legacy),
            ''DO 0'')
    INTO @fk_add_ddl, @fk_drop_ddl
    FROM information_schema.KEY_COLUMN_USAGE
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = @fk_table
      AND CONSTRAINT_NAME IN (@fk_legacy, @fk_name)
      AND COLUMN_NAME = @fk_column
      AND REFERENCED_TABLE_SCHEMA = DATABASE()
      AND REFERENCED_TABLE_NAME = @fk_parent
      AND REFERENCED_COLUMN_NAME = ''id''
';

SET @fk_table = 'shops', @fk_column = 'seller_id', @fk_parent = 'users',
    @fk_legacy = 'FKqu7p50yuiaukogi05ibair0ru', @fk_name = 'fk_shops_seller';
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'categories', @fk_column = 'parent_id', @fk_parent = 'categories',
    @fk_legacy = 'FKsaok720gsu4u2wrgbk10b5n8d', @fk_name = 'fk_categories_parent';
SET @fk_old_index = 'FKsaok720gsu4u2wrgbk10b5n8d', @fk_index = 'idx_categories_parent_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'products', @fk_column = 'shop_id', @fk_parent = 'shops',
    @fk_legacy = 'FK7kp8sbhxboponhx3lxqtmkcoj', @fk_name = 'fk_products_shop';
SET @fk_old_index = 'FK7kp8sbhxboponhx3lxqtmkcoj', @fk_index = 'idx_products_shop_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'products', @fk_column = 'category_id', @fk_parent = 'categories',
    @fk_legacy = 'FKog2rp4qthbtt2lfyhfo32lsw9', @fk_name = 'fk_products_category';
SET @fk_old_index = 'FKog2rp4qthbtt2lfyhfo32lsw9', @fk_index = 'idx_products_category_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'specific_products', @fk_column = 'product_id', @fk_parent = 'products',
    @fk_legacy = 'FK57b8i8x8vs46kqhja7e7utwg0', @fk_name = 'fk_specific_products_product';
SET @fk_old_index = 'FK57b8i8x8vs46kqhja7e7utwg0', @fk_index = 'idx_specific_products_product_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'cart_items', @fk_column = 'product_id', @fk_parent = 'products',
    @fk_legacy = 'FK1re40cjegsfvw58xrkdp6bac6', @fk_name = 'fk_cart_items_product';
SET @fk_old_index = 'FK1re40cjegsfvw58xrkdp6bac6', @fk_index = 'idx_cart_items_product_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'cart_items', @fk_column = 'specific_product_id', @fk_parent = 'specific_products',
    @fk_legacy = 'FK9uy2jd3ofwtrek8r9qfgptlek', @fk_name = 'fk_cart_items_specific_product';
SET @fk_old_index = 'FK9uy2jd3ofwtrek8r9qfgptlek', @fk_index = 'idx_cart_items_specific_product_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'cart_items', @fk_column = 'buyer_id', @fk_parent = 'users',
    @fk_legacy = 'FKqcfl3rdls766o76a23bdv2bvt', @fk_name = 'fk_cart_items_buyer';
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'orders', @fk_column = 'shop_id', @fk_parent = 'shops',
    @fk_legacy = 'FK21gttsw5evi5bbsvleui69d7r', @fk_name = 'fk_orders_shop';
SET @fk_old_index = 'FK21gttsw5evi5bbsvleui69d7r', @fk_index = 'idx_orders_shop_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'orders', @fk_column = 'buyer_id', @fk_parent = 'users',
    @fk_legacy = 'FKhtx3insd5ge6w486omk4fnk54', @fk_name = 'fk_orders_buyer';
SET @fk_old_index = 'FKhtx3insd5ge6w486omk4fnk54', @fk_index = 'idx_orders_buyer_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'order_items', @fk_column = 'shop_id', @fk_parent = 'shops',
    @fk_legacy = 'FK1iyu6dct493xc5al3u9x3mds4', @fk_name = 'fk_order_items_shop';
SET @fk_old_index = 'FK1iyu6dct493xc5al3u9x3mds4', @fk_index = 'idx_order_items_shop_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'order_items', @fk_column = 'specific_product_id', @fk_parent = 'specific_products',
    @fk_legacy = 'FK8o3e1gcs1oomealcutxvpk00r', @fk_name = 'fk_order_items_specific_product';
SET @fk_old_index = 'FK8o3e1gcs1oomealcutxvpk00r', @fk_index = 'idx_order_items_specific_product_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'order_items', @fk_column = 'order_id', @fk_parent = 'orders',
    @fk_legacy = 'FKbioxgbv59vetrxe0ejfubep1w', @fk_name = 'fk_order_items_order';
SET @fk_old_index = 'FKbioxgbv59vetrxe0ejfubep1w', @fk_index = 'idx_order_items_order_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'order_items', @fk_column = 'product_id', @fk_parent = 'products',
    @fk_legacy = 'FKocimc7dtr037rh4ls4l95nlfi', @fk_name = 'fk_order_items_product';
SET @fk_old_index = 'FKocimc7dtr037rh4ls4l95nlfi', @fk_index = 'idx_order_items_product_id';
EXECUTE resolve_core_fk_index;
PREPARE change_core_fk FROM @fk_index_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

SET @fk_table = 'payments', @fk_column = 'order_id', @fk_parent = 'orders',
    @fk_legacy = 'FK81gagumt0r8y3rmudcgpbk42l', @fk_name = 'fk_payments_order';
EXECUTE resolve_core_fk;
PREPARE change_core_fk FROM @fk_add_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;
PREPARE change_core_fk FROM @fk_drop_ddl;
EXECUTE change_core_fk;
DEALLOCATE PREPARE change_core_fk;

DEALLOCATE PREPARE resolve_core_fk;
DEALLOCATE PREPARE resolve_core_fk_index;

SET @fk_table = NULL, @fk_column = NULL, @fk_parent = NULL, @fk_legacy = NULL, @fk_name = NULL,
    @fk_old_index = NULL, @fk_index = NULL, @fk_index_ddl = NULL, @fk_add_ddl = NULL, @fk_drop_ddl = NULL;
