<?php
function db(): PDO {
  static $p=null; if($p) return $p;
  $p=new PDO('mysql:host=mysql-12afc69b-bk9905314586-605e.i.aivencloud.com;port=24364;dbname=defaultdb;charset=utf8mb4','avnadmin',getenv('DB_PASS'),[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION,PDO::ATTR_DEFAULT_FETCH_MODE=>PDO::FETCH_ASSOC,PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT=>false]);
  return $p;
}
