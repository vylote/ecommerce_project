-- Keep a checked foreign key in place while replacing the existing constraint.
-- Inspect the current state before each ALTER so a partial run can be resumed.
PREPARE resolve_address_fk_ddl FROM '
    SELECT IF(
        CASE @address_fk_step
            WHEN 1 THEN needs_swap AND NOT has_replacement
            WHEN 2 THEN has_original AND needs_swap AND has_replacement
            WHEN 3 THEN NOT has_original AND has_replacement
            WHEN 4 THEN has_original AND NOT needs_swap AND has_replacement
        END,
        CASE @address_fk_step
            WHEN 1 THEN ''ALTER TABLE addresses ADD CONSTRAINT fk_addresses_user_replacement FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE''
            WHEN 2 THEN ''ALTER TABLE addresses DROP FOREIGN KEY fk_addresses_user''
            WHEN 3 THEN ''ALTER TABLE addresses ADD CONSTRAINT fk_addresses_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE''
            WHEN 4 THEN ''ALTER TABLE addresses DROP FOREIGN KEY fk_addresses_user_replacement''
        END,
        ''DO 0''
    ) INTO @address_fk_ddl
    FROM (
        SELECT
            COUNT(CASE WHEN CONSTRAINT_NAME = ''fk_addresses_user'' THEN 1 END) > 0 AS has_original,
            COUNT(CASE WHEN CONSTRAINT_NAME = ''fk_addresses_user'' AND DELETE_RULE = ''CASCADE'' THEN 1 END) = 0 AS needs_swap,
            COUNT(CASE WHEN CONSTRAINT_NAME = ''fk_addresses_user_replacement'' AND DELETE_RULE = ''CASCADE'' THEN 1 END) > 0 AS has_replacement
        FROM information_schema.REFERENTIAL_CONSTRAINTS
        WHERE CONSTRAINT_SCHEMA = DATABASE()
          AND TABLE_NAME = ''addresses''
          AND REFERENCED_TABLE_NAME = ''users''
    ) AS fk_state
';

SET @address_fk_step = 1;
EXECUTE resolve_address_fk_ddl;
PREPARE change_address_fk FROM @address_fk_ddl;
EXECUTE change_address_fk;
DEALLOCATE PREPARE change_address_fk;

SET @address_fk_step = 2;
EXECUTE resolve_address_fk_ddl;
PREPARE change_address_fk FROM @address_fk_ddl;
EXECUTE change_address_fk;
DEALLOCATE PREPARE change_address_fk;

SET @address_fk_step = 3;
EXECUTE resolve_address_fk_ddl;
PREPARE change_address_fk FROM @address_fk_ddl;
EXECUTE change_address_fk;
DEALLOCATE PREPARE change_address_fk;

SET @address_fk_step = 4;
EXECUTE resolve_address_fk_ddl;
PREPARE change_address_fk FROM @address_fk_ddl;
EXECUTE change_address_fk;
DEALLOCATE PREPARE change_address_fk;

DEALLOCATE PREPARE resolve_address_fk_ddl;
SET @address_fk_step = NULL, @address_fk_ddl = NULL;
