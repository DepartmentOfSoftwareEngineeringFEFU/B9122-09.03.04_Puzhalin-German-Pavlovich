<?php

header("Access-Control-Allow-Origin: http://localhost:3000");
header("Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type, Authorization");
header("Access-Control-Allow-Credentials: true");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    http_response_code(200);
    exit;
}

$method = $_SERVER["REQUEST_METHOD"];
$uri = $_SERVER["REQUEST_URI"];
$uri = strtok($uri, '?');

if ($uri == "/users/")
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/users/\d+/$#", $uri))
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/users/\d+/researches/$#", $uri))
{
    require "controller.php";
    exit;
} 
else if (preg_match("#^/users/\d+/researches/\d+/$#", $uri))
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/users/\d+/researches/\d+/files/upload/?$#", $uri))
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/users/\d+/researches/\d+/files/$#", $uri))
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/users/\d+/researches/\d+/files/(.+)/$#", $uri))
{
    require "controller.php";
    exit;
}
// КОММИТЫ
else if (preg_match("#^/users/(\d+)/researches/(\d+)/commits/create/$#", $uri, $matches))
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/researches/(\d+)/commits/$#", $uri, $matches))
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/researches/\d+/versions/$#", $uri))
{
    if ($method == "GET")
        print "GET to ^/researches/\d+/versions/$\n";
    else if ($method == "POST")
        print "POST to ^/researches/\d+/versions/$\n";
    exit;
}
else if (preg_match("#/researches/\d+/versions/[[:alnum:]]+/#", $uri))
{
    if ($method == "GET")
        print "GET to /researches/\d+/versions/[[:alnum:]]+/\n";
    exit;
}
else if (preg_match("#^/researches/\d+/versions/[[:alnum:]]+/files/$#", $uri)) {
    if ($method == "GET")
        print "GET to /researches/\d+/versions/[[:alnum:]]+/files/\n";
    exit;
}
else if (
    preg_match("#^/researches/\d+/versions/[[:alnum:]]+/files/[[:alnum:]/]+/$#", $uri)) {
    if ($method == "GET")
        print "GET to ^/researches/\d+/versions/[[:alnum:]]+/files/[[:alnum:]/]+/$\n";
    exit;
}
else if (preg_match("#^/researches/\d+/branches/$#", $uri)) {
    if ($method == "GET")
        print "GET to ^/researches/\d+/branches/$\n";
    else if ($method == "POST")
        print "POST to ^/researches/\d+/branches/$\n";
    exit;   
}
else if (preg_match("#^/researches/\d+/branches/[[:alnum:]]+/$#", $uri)) {
    if ($method == "DELETE")
        print "DELETE to ^/researches/\d+/branches/[[:alnum:]]+/$\n";
    exit;    
}
else if (preg_match("#^/researches/\d+/merge/$#", $uri)) {
    if ($method == "POST")
        print "POST to ^/researches/\d+/merge/$\n";
    exit;
}
else if (preg_match("#^/researches/\d+/checkout/$#", $uri)) {
    if ($method == "POST")
        print "POST to ^/researches/\d+/checkout/$\n";
    exit;
}
else if (preg_match("#^/users/(\d+)/researches/(\d+)/status/$#", $uri, $matches))
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/users/(\d+)/researches/(\d+)/add/$#", $uri, $matches))
{
    require "controller.php";
    exit;
}
else if (preg_match("#^/users/(\d+)/researches/(\d+)/restore/$#", $uri, $matches))
{
    require "controller.php";
    exit;
}

http_response_code(404);