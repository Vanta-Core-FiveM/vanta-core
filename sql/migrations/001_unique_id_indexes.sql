-- Vanta Core migration 001: indexed lookups for unique character ids.
--
-- New characters get a phone number, bank account, fingerprint, wallet id and phone serial that must be
-- unique. Without these columns, every uniqueness check reads the whole players table. These virtual
-- columns take no disk space for the values themselves; only the indexes are stored.
--
-- Run this ONCE on an existing database (fresh installs from vanta.sql already include it).
-- Vanta Core detects the columns at startup, so nothing breaks if you never run it.
-- Works on MySQL 5.7+ and MariaDB 10.2+. Rows with invalid JSON are tolerated (the value is NULL).

ALTER TABLE `players`
  ADD COLUMN `vanta_phone` VARCHAR(100) GENERATED ALWAYS AS
    (LEFT(JSON_UNQUOTE(JSON_EXTRACT(IF(JSON_VALID(`charinfo`), `charinfo`, NULL), '$.phone')), 100)) VIRTUAL,
  ADD COLUMN `vanta_account` VARCHAR(100) GENERATED ALWAYS AS
    (LEFT(JSON_UNQUOTE(JSON_EXTRACT(IF(JSON_VALID(`charinfo`), `charinfo`, NULL), '$.account')), 100)) VIRTUAL,
  ADD COLUMN `vanta_fingerprint` VARCHAR(100) GENERATED ALWAYS AS
    (LEFT(JSON_UNQUOTE(JSON_EXTRACT(IF(JSON_VALID(`metadata`), `metadata`, NULL), '$.fingerprint')), 100)) VIRTUAL,
  ADD COLUMN `vanta_walletid` VARCHAR(100) GENERATED ALWAYS AS
    (LEFT(JSON_UNQUOTE(JSON_EXTRACT(IF(JSON_VALID(`metadata`), `metadata`, NULL), '$.walletid')), 100)) VIRTUAL,
  ADD COLUMN `vanta_serial` VARCHAR(100) GENERATED ALWAYS AS
    (LEFT(JSON_UNQUOTE(JSON_EXTRACT(IF(JSON_VALID(`metadata`), `metadata`, NULL), '$.phonedata.SerialNumber')), 100)) VIRTUAL,
  ADD INDEX `vanta_phone` (`vanta_phone`),
  ADD INDEX `vanta_account` (`vanta_account`),
  ADD INDEX `vanta_fingerprint` (`vanta_fingerprint`),
  ADD INDEX `vanta_walletid` (`vanta_walletid`),
  ADD INDEX `vanta_serial` (`vanta_serial`);
