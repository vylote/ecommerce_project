-- Rename the supporting index. If Hibernate already added its replacement,
-- remove the redundant index once the named index can support the foreign key.
SET @address_user_index_ddl = (
    SELECT CASE
        WHEN COUNT(*) = 2
            THEN 'ALTER TABLE addresses DROP INDEX FK1fa36y2oqhao3wgg2rw1pi459'
        WHEN COUNT(*) = 1 AND MAX(INDEX_NAME) = 'FK1fa36y2oqhao3wgg2rw1pi459'
            THEN 'ALTER TABLE addresses RENAME INDEX FK1fa36y2oqhao3wgg2rw1pi459 TO idx_addresses_user_id'
        ELSE 'DO 0'
    END
    FROM (
        SELECT INDEX_NAME
        FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = 'addresses'
          AND NON_UNIQUE = 1
          AND IS_VISIBLE = 'YES'
          AND INDEX_NAME IN ('FK1fa36y2oqhao3wgg2rw1pi459', 'idx_addresses_user_id')
        GROUP BY INDEX_NAME
        HAVING COUNT(*) = 1 AND MAX(COLUMN_NAME) = 'user_id' AND MAX(SUB_PART) IS NULL
    ) AS matching_indexes
);

PREPARE address_user_ddl FROM @address_user_index_ddl;
EXECUTE address_user_ddl;
DEALLOCATE PREPARE address_user_ddl;
SET @address_user_index_ddl = NULL;

-- Add the replacement before dropping the legacy key to keep referential checks active.
SET @address_user_add_fk = IF(EXISTS (
    SELECT 1
    FROM information_schema.REFERENTIAL_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = DATABASE()
      AND TABLE_NAME = 'addresses'
      AND CONSTRAINT_NAME = 'fk_addresses_user'
), 'DO 0', 'ALTER TABLE addresses ADD CONSTRAINT fk_addresses_user FOREIGN KEY (user_id) REFERENCES users (id)');

PREPARE address_user_ddl FROM @address_user_add_fk;
EXECUTE address_user_ddl;
DEALLOCATE PREPARE address_user_ddl;
SET @address_user_add_fk = NULL;

SET @address_user_drop_fk = IF(EXISTS (
    SELECT 1
    FROM information_schema.REFERENTIAL_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = DATABASE()
      AND TABLE_NAME = 'addresses'
      AND CONSTRAINT_NAME = 'FK1fa36y2oqhao3wgg2rw1pi459'
), 'ALTER TABLE addresses DROP FOREIGN KEY FK1fa36y2oqhao3wgg2rw1pi459', 'DO 0');

PREPARE address_user_ddl FROM @address_user_drop_fk;
EXECUTE address_user_ddl;
DEALLOCATE PREPARE address_user_ddl;
SET @address_user_drop_fk = NULL;
