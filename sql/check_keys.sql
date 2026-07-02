-- Replace &tabname with your table name exactly as in Informix (case-sensitive).
-- Run in Informix to see what the Java sync uses for key discovery.

-- 1) Get tabid for the table (Java passes table name as-is, no uppercase)
SELECT tabid FROM systables WHERE tabname = '&tabname';
-- Use the tabid value in the next queries (e.g. 123).

-- 2) Primary key index (constrtype 'P')
SELECT idxname FROM sysconstraints WHERE tabid = &tabid AND constrtype = 'P';

-- 3) Unique constraint from sysconstraints (constrtype 'U')
SELECT idxname FROM sysconstraints WHERE tabid = &tabid AND constrtype = 'U';

-- 4) Unique indexes from sysindexes (idxtype 'U' or 'u')
SELECT idxname, idxtype FROM sysindexes WHERE tabid = &tabid AND (idxtype = 'U' OR idxtype = 'u');

-- 5) All indexes on the table (to see idxtype values if different)
SELECT idxname, idxtype FROM sysindexes WHERE tabid = &tabid;

-- 6) Index parts for a given idxname (replace &idxname with one of the names from above)
SELECT part1, part2, part3, part4, part5, part6, part7, part8,
       part9, part10, part11, part12, part13, part14, part15, part16
FROM sysindexes WHERE tabid = &tabid AND idxname = '&idxname';

-- 7) Map colno to colname for the table
SELECT colno, colname FROM syscolumns WHERE tabid = &tabid ORDER BY colno;
