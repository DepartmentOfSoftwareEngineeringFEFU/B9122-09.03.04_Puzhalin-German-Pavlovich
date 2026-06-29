<?php

$users_db = 'users.csv';
$researches_db = 'researches.json';

require 'user_model.php';
require 'research_model.php';

// ===== КОММИТЫ =====

// ПОЛУЧЕНИЕ КОММИТОВ
if (preg_match("#^/researches/(\d+)/commits/$#", $uri, $matches))
{
    $research_id = $matches[1];
    
    if ($method == "GET") {
        try {
            $commits = getResearchCommits($research_id);
            if (!is_array($commits)) {
                $commits = [];
            }
            http_response_code(200);
            header("Content-Type: application/json");
            echo json_encode($commits, JSON_PRETTY_PRINT);
        } catch (Exception $e) {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Failed to load commits: " . $e->getMessage()]
            ]);
        }
        exit;
    }
    else if ($method == "POST") {
        $input = json_decode(file_get_contents("php://input"), true);
        $commits = $input['commits'] ?? [];
        
        if (empty($commits)) {
            http_response_code(400);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["No commits provided"]
            ]);
            exit;
        }
        
        try {
            $result = saveResearchCommits($research_id, $commits);
            if ($result) {
                http_response_code(200);
                header("Content-Type: application/json");
                echo json_encode([
                    "status" => "success",
                    "message" => "Commits uploaded",
                    "count" => count($commits)
                ]);
            } else {
                http_response_code(500);
                header("Content-Type: application/json");
                echo json_encode([
                    "status" => "failure",
                    "errors" => ["Failed to save commits"]
                ]);
            }
        } catch (Exception $e) {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Failed to save commits: " . $e->getMessage()]
            ]);
        }
        exit;
    }
}

// СОЗДАНИЕ КОММИТА
else if (preg_match("#^/users/(\d+)/researches/(\d+)/commits/create/$#", $uri, $matches))
{
    $user_id = $matches[1];
    $research_id = $matches[2];
    
    error_log("=== COMMIT CREATE START ===");
    error_log("user_id: $user_id, research_id: $research_id");
    error_log("method: $method");
    
    if ($method == "POST") {
        $input = json_decode(file_get_contents("php://input"), true);
        error_log("Input: " . json_encode($input));
        
        $message = $input['message'] ?? '';
        $files = $input['files'] ?? [];
        
        error_log("message: $message");
        error_log("files: " . json_encode($files));
        
        if (empty($message)) {
            http_response_code(400);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Commit message is required"]
            ]);
            exit;
        }
        
        try {
            $research = getResearchById($user_id, $research_id);
            error_log("research: " . json_encode($research));
            
            if (!$research) {
                throw new ResearchNotFoundException();
            }
            
            $user = getUserById($user_id);
            error_log("user: " . json_encode($user));
            
            if (!$user) {
                throw new UserNotFoundException();
            }
            $username = $user['username'];
            error_log("username: $username");
            
            $repo_path = __DIR__ . '/researches/' . $username . '/' . $research['name'];
            error_log("repo_path: $repo_path");
            
            if (!file_exists($repo_path)) {
                http_response_code(404);
                header("Content-Type: application/json");
                echo json_encode([
                    "status" => "failure",
                    "errors" => ["Research directory not found"]
                ]);
                exit;
            }
            
            $current_dir = getcwd();
            chdir($repo_path);
            error_log("chdir to: $repo_path");
            
            // Добавляем файлы в индекс
            if (!empty($files)) {
                foreach ($files as $file) {
                    $escaped_file = escapeshellarg($file);
                    $cmd = "myvcs add $escaped_file 2>&1";
                    error_log("Executing: $cmd");
                    exec($cmd, $output, $return_code);
                    error_log("return_code: $return_code");
                    error_log("output: " . implode("\n", $output));
                    if ($return_code !== 0) {
                        throw new Exception("Failed to add file: $file - " . implode("\n", $output));
                    }
                }
            }
            
            // Создаём коммит
            $escaped_message = escapeshellarg($message);
            $cmd = "myvcs fix -m $escaped_message 2>&1";
            error_log("Executing: $cmd");
            exec($cmd, $output, $return_code);
            error_log("fix return_code: $return_code");
            error_log("fix output: " . implode("\n", $output));
            
            if ($return_code !== 0) {
                throw new Exception("Failed to create commit: " . implode("\n", $output));
            }
            
            $commit_hash = trim(end($output));
            error_log("commit_hash: $commit_hash");
            
            // Экспортируем коммиты
            $cmd = "myvcs export-commits 2>&1";
            error_log("Executing: $cmd");
            exec($cmd, $commits_json, $return_code);
            error_log("export return_code: $return_code");
            
            $commits_data = json_decode(implode("\n", $commits_json), true);
            error_log("commits_data: " . json_encode($commits_data));
            
            chdir($current_dir);
            
            if ($commits_data) {
                saveResearchCommits($research_id, $commits_data);
            }
            
            http_response_code(201);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "success",
                "message" => "Commit created",
                "commit_hash" => $commit_hash,
                "commits" => $commits_data
            ]);
            
        } catch (Exception $e) {
            error_log("ERROR: " . $e->getMessage());
            error_log("Stack trace: " . $e->getTraceAsString());
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => [$e->getMessage()]
            ]);
        }
        exit;
    }
}

// ==================== ПОЛЬЗОВАТЕЛИ ====================

if (preg_match("#^/users/$#", $uri))
{
    if ($method == "GET") {

        try {

            $users = getUsers();

        } catch (UsersDbIsNotReadableException $e) {

            http_response_code(500);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Cannot read users database"]
            ], JSON_PRETTY_PRINT);
            exit;

        }

        http_response_code(200);
        header("Content-Type: application/json");
        print json_encode($users, JSON_PRETTY_PRINT);

    } else if ($method == "POST") {

        $request_body_decoded = json_decode(
            file_get_contents("php://input"), true
        );

        if (!$request_body_decoded) {     
            http_response_code(400);
            header("Content-Type: application/json");
            print json_encode([
                "username" => null,
                "name" => null,
                "email" => null,
                "password" => null,
                "status" => "failure",
                "errors" => ["Invalid input"],
            ]);
            exit;
        }

        $user_data = [
            "username" => $request_body_decoded["username"],
            "name" => $request_body_decoded["name"],
            "email" => $request_body_decoded["email"] ?? '',  // ← добавить email
            "password" => $request_body_decoded["password"],
        ];

        try {

            createUser($user_data);

        } catch (DuplicateUserFoundException $e) {

            http_response_code(409);
            header("Content-Type: application/json");

            $user_data["status"] = "failure";
            $user_data["errors"] = ["Duplicate user is found"];

            print json_encode(
                $user_data,
                JSON_PRETTY_PRINT
            );

            exit;

        } catch (UsersDbIsNotReadableException $e) {

            http_response_code(500);
            header("Content-Type: application/json");

            $user_data["status"] = "failure";
            $user_data["errors"] = ["Users DB not exist or not writable"];

            print json_encode(
                $user_data,
                JSON_PRETTY_PRINT
            );

            exit;

        } 

        $user_data["status"] = "success";
        $user_data["errors"] = [];

        http_response_code(201);
        header("Content-Type: application/json");
        print json_encode(
            $user_data,
            JSON_PRETTY_PRINT
        );
    }
    exit;

}
else if (preg_match("#^/users/(\d+)/$#", $uri, $matches))
{
    $id = $matches[1];
    $errors = [];

    if ($method == "GET") {

        try {

            $user = getUserById($id);

        } catch (UsersDbIsNotReadableException $e) {

            http_response_code(500);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Users DB is not found or not readable"]
            ], JSON_PRETTY_PRINT);
            exit;

        }

        if (!$user) {
            http_response_code(404);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["User with such ID not found"]
            ], JSON_PRETTY_PRINT);
            exit;
        }

        http_response_code(200);
        header("Content-Type: application/json");
        print json_encode([
            "username" => $user["username"],
            "name" => $user["name"],
            "password" => $user["password"],
            "status" => "success",
            "errors" => []
        ], JSON_PRETTY_PRINT);

    } else if ($method == "DELETE") {

        try {

            deleteUserById($id);
            http_response_code(204);

        } catch (UsersDbIsNotReadableException | UsersDbIsNotWritableException $e) {

            http_response_code(500);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["User DB is not writable or not readable or not exist"]
            ], JSON_PRETTY_PRINT);

        } catch (UserStillHasResearchesException $e) {

            http_response_code(409);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["User researches left"]
            ], JSON_PRETTY_PRINT);

        } catch (UserNotFoundException $e) {

            http_response_code(404);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["User with such ID not found"]
            ], JSON_PRETTY_PRINT);

        }

    }

    exit;

}

// ==================== ИССЛЕДОВАНИЯ ====================

else if (preg_match("#^/users/(\d+)/researches/$#", $uri, $matches))
{
    $id = (int)$matches[1];

    if ($method == "GET") 
    {
        try
        {
            $reseaches = getUserResearches($id);
        }
        catch (ResearchesDbIsNotReadableException $e)
        {
            http_response_code(500);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Researches DB not readable or not exist"]
            ], JSON_PRETTY_PRINT);
            exit;
        }
        http_response_code(200);
        header("Content-Type: application/json");
        print json_encode(
            $reseaches,
            JSON_PRETTY_PRINT
        );
    }
    else if ($method == "POST")
    {
        $json = file_get_contents("php://input");
        $data = json_decode($json, true);
        if (!$data)
        {
           http_response_code(400);
           header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Got invalid JSON"]
            ], JSON_PRETTY_PRINT);
            exit;   
        }

        try
        {
            $createdResearch = createResearch($id, $data);
        }
        catch (ResearchesDbIsNotWritableException $e)
        {
            http_response_code(500);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Researches DB not exist or not writable"]
            ], JSON_PRETTY_PRINT);
            exit; 
        }

        http_response_code(201);
        header("Content-Type: application/json");
        print json_encode($createdResearch, JSON_PRETTY_PRINT);
    }
    exit;

}
else if (preg_match("#^/users/(\d+)/researches/(\d+)/$#", $uri, $matches))
{
    $user_id = $matches[1];
    $research_id = $matches[2];

    if ($method == "GET")
    {
        $research = null;
        try
        {
            $research = getResearchById($user_id, $research_id);
        }
        catch (ResearchesDbIsNotReadableException $e)
        {
            http_response_code(500);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Researches DB not exist or not readable"]
            ], JSON_PRETTY_PRINT);
            exit;
        }
        catch (ResearchNotFoundException $e)
        {
            http_response_code(404);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Research not found"]
            ], JSON_PRETTY_PRINT);
            exit;
        }

        http_response_code(200);
        header("Content-Type: application/json");
        print json_encode(
            $research,
            JSON_PRETTY_PRINT
        );
    }
    else if ($method == "DELETE")
    {
        try
        {
            deleteResearch($user_id, $research_id);
        }
        catch (ResearchesDbIsNotWritableException | ResearchesDbIsNotReadableException $e)
        {
            http_response_code(500);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Researches DB not exist or not writable or not readable"]
            ], JSON_PRETTY_PRINT);
            exit;
        }
        catch (ResearchNotFoundException $e)
        {
            http_response_code(404);
            header("Content-Type: application/json");
            print json_encode([
                "status" => "failure",
                "errors" => ["Research not found"]
            ], JSON_PRETTY_PRINT);
            exit;
        }

        http_response_code(204);
    }
    exit;

}

// ==================== ФАЙЛЫ ИССЛЕДОВАНИЙ ====================


else if (preg_match("#^/users/(\d+)/researches/(\d+)/files/upload/?$#", $uri, $matches))
{
    $user_id = $matches[1];
    $research_id = $matches[2];
    
    if ($method == "POST")
    {
        try
        {
            if (!isset($_FILES['file']) || $_FILES['file']['error'] !== UPLOAD_ERR_OK) {
                throw new FileNotUploadedException();
            }
            
            $uploaded_file = $_FILES['file'];
            $filename = $uploaded_file['name'];
            $tmp_path = $uploaded_file['tmp_name'];
            
            $result = moveFileToResearch($user_id, $research_id, $filename, $tmp_path);
            
            http_response_code(201);
            header("Content-Type: application/json");
            echo json_encode([
                "name" => $result["name"]
            ], JSON_PRETTY_PRINT);
        }
        catch (FileNotUploadedException $e)
        {
            http_response_code(400);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["No file uploaded"]
            ]);
        }
        catch (ResearchNotFoundException $e)
        {
            http_response_code(404);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Research not found"]
            ]);
        }
        catch (UserNotFoundException $e)
        {
            http_response_code(404);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["User not found"]
            ]);
        }
        catch (FileMoveException $e)
        {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Failed to save file"]
            ]);
        }
        exit;
    }
}

else if (preg_match("#^/users/(\d+)/researches/(\d+)/files/$#", $uri, $matches))
{
    $user_id = $matches[1];
    $research_id = $matches[2];

    if ($method == "GET")
    {
        try
        {
            $files = getResearchFilesWithContent($user_id, $research_id);
        }
        catch (ResearchesDbIsNotReadableException $e)
        {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Database error"]
            ]);
            exit;
        }
        catch (ResearchNotFoundException $e)
        {
            http_response_code(404);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Research not found"]
            ]);
            exit;         
        }
        
        http_response_code(200);
        header("Content-Type: application/json");
        echo json_encode($files, JSON_PRETTY_PRINT);
        exit;
    }
    else if ($method == "DELETE")
    {
        $jsonString = file_get_contents("php://input");
        $array = json_decode($jsonString, true);
        $filename = $array["filename"] ?? null;

        if (!$filename) {
            http_response_code(400);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["filename is required"]
            ]);
            exit;
        }

        try
        {
            $ok = deleteResearchFile($user_id, $research_id, $filename);
        }
        catch (UserNotFoundException $e)
        {
            http_response_code(404);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["User not found"]
            ]);
            exit;
        }
        catch (ResearchNotFoundException $e)
        {
            http_response_code(404);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Research not found"]
            ]);
            exit;
        }

        if (!$ok) {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Failed to delete file"]
            ]);
            exit;
        }

        http_response_code(204);
        exit;
    }
    exit;
}

// ==================== КОММИТЫ ====================

else if (preg_match("#^/researches/(\d+)/commits/$#", $uri, $matches))
{
    $research_id = $matches[1];
    error_log("GET /researches/$research_id/commits/ called");
    
    if ($method == "GET") {
        try {
            error_log("Calling getResearchCommits($research_id)");
            $commits = getResearchCommits($research_id);
            error_log("getResearchCommits returned: " . json_encode($commits));
            
            if (!is_array($commits)) {
                $commits = [];
            }
            http_response_code(200);
            header("Content-Type: application/json");
            echo json_encode($commits, JSON_PRETTY_PRINT);
        } catch (Exception $e) {
            error_log("Error in GET /researches/$research_id/commits/: " . $e->getMessage());
            error_log("Stack trace: " . $e->getTraceAsString());
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Failed to load commits: " . $e->getMessage()]
            ]);
        }
        exit;
    }
}

else if (preg_match("#^/researches/(\d+)/commits/add$#", $uri, $matches))
{
    $research_id = $matches[1];
    
    if ($method == "POST") {
        $input = json_decode(file_get_contents("php://input"), true);
        $commit = $input['commit'] ?? [];
        
        if (empty($commit)) {
            http_response_code(400);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["No commit provided"]
            ]);
            exit;
        }
        
        $result = addResearchCommit($research_id, $commit);
        if ($result) {
            http_response_code(201);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "success",
                "message" => "Commit added"
            ]);
        } else {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Failed to add commit"]
            ]);
        }
        exit;
    }
}

// СОЗДАНИЕ КОММИТА
else if (preg_match("#^/users/(\d+)/researches/(\d+)/commits/create/$#", $uri, $matches))
{
    $user_id = $matches[1];
    $research_id = $matches[2];
    
    if ($method == "POST") {
        $input = json_decode(file_get_contents("php://input"), true);
        $message = $input['message'] ?? '';
        $files = $input['files'] ?? [];
        
        if (empty($message)) {
            http_response_code(400);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["Commit message is required"]
            ]);
            exit;
        }
        
        try {
            $research = getResearchById($user_id, $research_id);
            if (!$research) {
                throw new ResearchNotFoundException();
            }
            
            $username = getUsernameById($user_id);
            $repo_path = __DIR__ . '/researches/' . $username . '/' . $research['name'];
            
            if (!file_exists($repo_path)) {
                http_response_code(404);
                header("Content-Type: application/json");
                echo json_encode([
                    "status" => "failure",
                    "errors" => ["Research directory not found"]
                ]);
                exit;
            }
            
            $current_dir = getcwd();
            chdir($repo_path);
            
            // Добавляем файлы
            if (!empty($files)) {
                foreach ($files as $file) {
                    $escaped_file = escapeshellarg($file);
                    exec("myvcs add $escaped_file 2>&1", $output, $return_code);
                    if ($return_code !== 0) {
                        throw new Exception("Failed to add file: $file");
                    }
                }
            }
            
            // Создаём коммит
            $escaped_message = escapeshellarg($message);
            exec("myvcs fix -m $escaped_message 2>&1", $output, $return_code);
            
            if ($return_code !== 0) {
                throw new Exception("Failed to create commit: " . implode("\n", $output));
            }
            
            $commit_hash = trim(end($output));
            
            // Экспортируем коммиты — ПРАВИЛЬНЫЙ СПОСОБ
            exec("myvcs export-commits 2>&1", $commits_output, $return_code);
            $commits_string = implode("\n", $commits_output);
            $commits_data = json_decode($commits_string, true);
            
            // Если JSON не распарсился, пробуем найти массив внутри
            if ($commits_data === null) {
                // Может быть вывод содержит лишние пробелы
                $commits_string = trim($commits_string);
                $commits_data = json_decode($commits_string, true);
            }
            
            chdir($current_dir);
            
            if ($commits_data && is_array($commits_data)) {
                saveResearchCommits($research_id, $commits_data);
            }
            
            http_response_code(201);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "success",
                "message" => "Commit created",
                "commit_hash" => $commit_hash,
                "commits" => $commits_data
            ]);
            
        } catch (Exception $e) {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => [$e->getMessage()]
            ]);
        }
        exit;
    }
}

// ==================== ВЕРСИИ (ЗАГЛУШКИ) ====================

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

// ==================== ВЕТКИ (ЗАГЛУШКИ) ====================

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

// ==================== СЛИЯНИЕ (ЗАГЛУШКА) ====================

else if (preg_match("#^/researches/\d+/merge/$#", $uri)) {
    if ($method == "POST")
        print "POST to ^/researches/\d+/merge/$\n";
    exit;
}

// ==================== ПЕРЕКЛЮЧЕНИЕ (ЗАГЛУШКА) ====================

else if (preg_match("#^/researches/\d+/checkout/$#", $uri)) {
    if ($method == "POST")
        print "POST to ^/researches/\d+/checkout/$\n";
    exit;
}

// СТАТУС ФАЙЛОВ (myvcs status)
else if (preg_match("#^/users/(\d+)/researches/(\d+)/status/$#", $uri, $matches))
{
    $user_id = $matches[1];
    $research_id = $matches[2];
    
    if ($method == "GET") {
        try {
            $research = getResearchById($user_id, $research_id);
            if (!$research) {
                throw new ResearchNotFoundException();
            }
            
            $user = getUserById($user_id);
            if (!$user) {
                throw new UserNotFoundException();
            }
            $username = $user['username'];
            
            $repo_path = __DIR__ . '/researches/' . $username . '/' . $research['name'];
            
            if (!file_exists($repo_path)) {
                http_response_code(404);
                header("Content-Type: application/json");
                echo json_encode([
                    "status" => "failure",
                    "errors" => ["Research directory not found"]
                ]);
                exit;
            }
            
            $current_dir = getcwd();
            chdir($repo_path);
            exec("myvcs status 2>&1", $output, $return_code);
            chdir($current_dir);
            
            $status_output = implode("\n", $output);
            
            // ОТЛАДКА
            error_log("=== RAW MYVCS STATUS OUTPUT ===");
            error_log($status_output);
            error_log("=== END RAW MYVCS STATUS OUTPUT ===");
            
            $result = parseMyvcsStatus($status_output);
            
            // ОТЛАДКА: что получилось после парсинга
            error_log("=== PARSED RESULT ===");
            error_log(json_encode($result));
            error_log("=== END PARSED RESULT ===");
            
            http_response_code(200);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "success",
                "data" => $result
            ]);
            
        } catch (Exception $e) {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => [$e->getMessage()]
            ]);
        }
        exit;
    }
}
// ДОБАВЛЕНИЕ ФАЙЛА В ИНДЕКС
else if (preg_match("#^/users/(\d+)/researches/(\d+)/add/$#", $uri, $matches))
{
    $user_id = $matches[1];
    $research_id = $matches[2];
    
    if ($method == "POST") {
        $input = json_decode(file_get_contents("php://input"), true);
        $filename = $input['filename'] ?? '';
        
        if (empty($filename)) {
            http_response_code(400);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["filename is required"]
            ]);
            exit;
        }
        
        try {
            $research = getResearchById($user_id, $research_id);
            if (!$research) {
                throw new ResearchNotFoundException();
            }
            
            $user = getUserById($user_id);
            if (!$user) {
                throw new UserNotFoundException();
            }
            $username = $user['username'];
            
            $repo_path = __DIR__ . '/researches/' . $username . '/' . $research['name'];
            
            if (!file_exists($repo_path)) {
                http_response_code(404);
                header("Content-Type: application/json");
                echo json_encode([
                    "status" => "failure",
                    "errors" => ["Research directory not found"]
                ]);
                exit;
            }
            
            $current_dir = getcwd();
            chdir($repo_path);
            
            $escaped_file = escapeshellarg($filename);
            exec("myvcs add $escaped_file 2>&1", $output, $return_code);
            chdir($current_dir);
            
            if ($return_code !== 0) {
                throw new Exception("Failed to add file: " . implode("\n", $output));
            }
            
            http_response_code(200);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "success",
                "message" => "File added to index",
                "filename" => $filename
            ]);
            
        } catch (Exception $e) {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => [$e->getMessage()]
            ]);
        }
        exit;
    }
}
else if (preg_match("#^/users/(\d+)/researches/(\d+)/restore/$#", $uri, $matches))
{
    $user_id = $matches[1];
    $research_id = $matches[2];
    
    if ($method == "POST") {
        $input = json_decode(file_get_contents("php://input"), true);
        $filename = $input['filename'] ?? '';
        
        if (empty($filename)) {
            http_response_code(400);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => ["filename is required"]
            ]);
            exit;
        }
        
        try {
            $research = getResearchById($user_id, $research_id);
            if (!$research) {
                throw new ResearchNotFoundException();
            }
            
            $user = getUserById($user_id);
            if (!$user) {
                throw new UserNotFoundException();
            }
            $username = $user['username'];
            
            $repo_path = __DIR__ . '/researches/' . $username . '/' . $research['name'];
            
            if (!file_exists($repo_path)) {
                http_response_code(404);
                header("Content-Type: application/json");
                echo json_encode([
                    "status" => "failure",
                    "errors" => ["Research directory not found"]
                ]);
                exit;
            }
            
            $current_dir = getcwd();
            chdir($repo_path);
            
            $escaped_file = escapeshellarg($filename);
            exec("myvcs restore $escaped_file 2>&1", $output, $return_code);
            chdir($current_dir);
            
            if ($return_code !== 0) {
                throw new Exception("Failed to restore file: " . implode("\n", $output));
            }
            
            http_response_code(200);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "success",
                "message" => "File removed from index",
                "filename" => $filename
            ]);
            
        } catch (Exception $e) {
            http_response_code(500);
            header("Content-Type: application/json");
            echo json_encode([
                "status" => "failure",
                "errors" => [$e->getMessage()]
            ]);
        }
        exit;
    }
}

// Функция для парсинга myvcs status
function parseMyvcsStatus($output) {
    $result = [
        'tracked' => [],
        'modified' => [],
        'untracked' => [],
        'deleted' => [],
        'branch' => '',
        'commit' => ''
    ];
    
    $lines = explode("\n", $output);
    $current_section = null;
    
    foreach ($lines as $line) {
        $trimmed = trim($line);
        if ($trimmed === '') continue;
        
        // Ветка
        if (strpos($trimmed, 'On branch') === 0) {
            $result['branch'] = trim(substr($trimmed, 10));
            continue;
        }
        
        // Коммит
        if (strpos($trimmed, 'On commit') === 0) {
            $result['commit'] = trim(substr($trimmed, 10));
            continue;
        }
        
        if ($trimmed == 'No commits yet') {
            continue;
        }
        
        // Определяем секции
        if ($trimmed == 'Changes to be committed:') {
            $current_section = 'modified';
            continue;
        }
        if ($trimmed == 'Changes not staged for commit:') {
            $current_section = 'deleted';
            continue;
        }
        if ($trimmed == 'Tracked files (unchanged):') {
            $current_section = 'tracked';
            continue;
        }
        if ($trimmed == 'Untracked files:') {
            $current_section = 'untracked';
            continue;
        }
        
        // Подсказки — НЕ сбрасываем секцию!
        if (strpos($trimmed, '(use "myvcs') === 0) {
            continue;
        }
        
        // Если строка начинается с табуляции — это файл
        if ($current_section && preg_match('/^\t(.+)$/', $line, $matches)) {
            $filename = trim($matches[1]);
            // Убираем префиксы типа "modified:   "
            $filename = preg_replace('/^(modified|deleted):\s*/', '', $filename);
            if (!empty($filename) && $filename != 'nothing to commit, working tree clean') {
                $result[$current_section][] = $filename;
            }
        }
        
        // Если строка содержит "nothing to commit", сбрасываем секцию
        if (strpos($trimmed, 'nothing to commit') === 0) {
            $current_section = null;
        }
    }
    
    return $result;
}
// ==================== 404 ====================

http_response_code(404);