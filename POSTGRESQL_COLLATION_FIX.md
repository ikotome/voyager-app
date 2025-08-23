# PostgreSQL Collation Version Mismatch 対応方法
#
# もしPostgreSQLでcollation version mismatch警告が出る場合は、
# 以下のSQLコマンドで解決できます：
#
# ALTER DATABASE your_database_name REFRESH COLLATION VERSION;
#
# 例：
# ALTER DATABASE myapp_development REFRESH COLLATION VERSION;
# ALTER DATABASE myapp_test REFRESH COLLATION VERSION;
# ALTER DATABASE myapp_production REFRESH COLLATION VERSION;
#
# このファイルは開発用の参考情報です。
