# 数据库初始化

正式启用新账套时，在一个全新的 MySQL 数据库中初始化。应用当前按单数据库、单账套部署。

## Windows

从项目根目录运行。脚本在数据库已存在时停止。

```powershell
./sql/init-new-ledger.ps1 -MySqlClient mysql.exe -Database finance_new -User root -PromptPassword
```

如果 MySQL 使用自定义端口，追加 `-Port`。如果客户端不在 PATH，传入 mysql.exe 的完整路径。
也可手动新建同名空库，并在同一个连接上依次执行 `schema.sql`、`fix_columns.sql`、`new-ledger-seed.sql` 和 `26-audit-fixes.sql`，遇错即停止。

新账套仅初始化科目、字典、菜单、角色、系统参数和当前月份等基础配置。凭证、余额、往来单据和出纳流水均为空。管理员账号在设置密码前处于无法登录状态。由部署人员在可信环境生成新密码的 BCrypt 哈希，通过数据库客户端设置 `sys_user` 中 `id = 1` 的 `password`。应用启动使用独立的数据库账号及 `DB_URL`、`DB_USERNAME`、`DB_PASSWORD` 和随机 `JWT_SECRET`。配置公司和现金账户，建立独立的制单与审核账号后即可开始录入。

`00-full-database.sql` 是历史样例导出，依赖已有表结构。`data.sql` 和 `25-upgrade-data.sql` 也包含历史样例数据，应留在测试环境。
