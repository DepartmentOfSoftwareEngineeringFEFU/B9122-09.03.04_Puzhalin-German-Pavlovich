<?php


define('RESEARCHES_PATH', './researches');


class ResearchNotFoundException extends Exception {}

class ResearchesDbIsNotWritableException extends Exception {}
class ResearchesDbIsNotReadableException extends Exception {}

class FileNotUploadedException extends Exception {}



function researchesDbIsWritable()
{
    return is_writable('researches.json');
}


function researchesDbIsReadable()
{
    return is_readable('researches.json');
}


function getAllResearches()
{
    $json = file_get_contents('researches.json');
    $data = json_decode($json, true);
    
    return $data;
}


function filterResearchesByCreator($id, &$researches)
{
    $result = [];
    foreach ($researches as $r) {
        if ($r['creator_id'] == $id) {
            $result[] = $r;
        }
    }
    return $result;   
}

function getUserResearchesInternal($creatorId)
{
    if (!file_exists('researches.json')) {
        return null;
    }

    $researches = getAllResearches();
    
    $userResearches = filterResearchesByCreator(
        $creatorId,
        $researches
    );
    
    return $userResearches;
}


function getUserResearches($creator_id)
{
    if (!researchesDbIsReadable()) {
        throw new ResearchesDbIsNotReadableException();
    }

    $researches = getAllResearches();

    $user_researches = filterResearchesByCreator(
        $creator_id,
        $researches
    );
    
    return $user_researches;
}


function getResearchById($creator_id, $research_id)
{
    if (!researchesDbIsReadable()) {
        throw new ResearchesDbIsNotReadableException();
    }

    $researches = getAllResearches();
    
    $found = null;

    foreach ($researches as $research) {
        if ($research['creator_id'] == $creator_id &&
            $research['id'] == $research_id) 
        {
            $found = $research;
        }
    }
    
    if (is_null($found)) {
        throw new ResearchNotFoundException();
    }

    return $found;
}


function getResearchByName($creator_id, $name)
{
    $researches = getUserResearches($creator_id);
    
    foreach ($researches as $research) {
        if ($research['name'] == $name) {
            return $research;
        }
    }
    
    return null;
}


function getNextResearchId()
{
    $researches = getAllResearches();

    $next_id = 1;
    foreach ($researches as $research) {
        if ($research['id'] >= $next_id) {
            $next_id = $research['id'] + 1;
        }
    }

    return $next_id;
}


function fillResearchesDb($researches)
{
    file_put_contents('researches.json', json_encode($researches, JSON_PRETTY_PRINT));
}


function createResearch($creator_id, $research_data)
{
    if (!file_exists('researches.json')) {
        $data = [];
    } else {
        $json = file_get_contents('researches.json');
        $data = json_decode($json, true);
        if ($data === null) {
            $data = [];
        }
    }
    
    // Находим следующий ID
    $next_id = 1;
    if (!empty($data)) {
        foreach ($data as $research) {
            if (isset($research['id']) && $research['id'] >= $next_id) {
                $next_id = $research['id'] + 1;
            }
        }
    }
    
    // Получаем данные пользователя
    $user = getUserById($creator_id);
    $username = $user ? $user['username'] : 'unknown';
    $fullname = $user ? $user['name'] : '';
    $email = $user ? $user['email'] : '';
    
    // Путь к папке исследования
    $research_dir = __DIR__ . '/researches/' . $username . '/' . $research_data['name'];
    
    // Создаём директорию
    if (!file_exists($research_dir)) {
        mkdir($research_dir, 0777, true);
    }
    
    // ========== ИНИЦИАЛИЗАЦИЯ И НАСТРОЙКА myvcs ==========
    $current_dir = getcwd();
    chdir($research_dir);
    
    // 1. myvcs init
    exec("myvcs init 2>&1", $output, $return_code);
    
    // 2. myvcs config (если есть данные пользователя)
    if (!empty($fullname)) {
        $escaped_fullname = escapeshellarg($fullname);
        exec("myvcs config -L fullname=$escaped_fullname 2>&1", $output, $return_code);
    }
    
    if (!empty($email)) {
        $escaped_email = escapeshellarg($email);
        exec("myvcs config -L email=$escaped_email 2>&1", $output, $return_code);
    }
    
    chdir($current_dir);
    // =====================================================
    
    $new_research = [
        'id' => $next_id,
        'creator_id' => $creator_id,
        'name' => $research_data['name'],
        'description' => $research_data['description'],
        'created_at' => time(),
        'versions' => []
    ];
    
    $data[] = $new_research;
    file_put_contents('researches.json', json_encode($data, JSON_PRETTY_PRINT));
    
    return $new_research;
}

function deleteResearch($creator_id, $research_id)
{
    function deleteResearchDirectory($creator_id, $research_id)
    {
        $user = getUserById($creator_id);
        $research = getResearchById($creator_id, $research_id);

        # Лучше написать normalize_string(), которая пробелы заменяет на тирешки (или нижние подчеркивания)
        $command = sprintf(
            'rm -rf %s/%s/\'%s\'',
            RESEARCHES_PATH,
            $user['username'],
            $research['name']
        );

        system($command);
    }

    if (!researchesDbIsWritable()) {
        throw new ResearchesDbIsNotWritableException();
    }
    if (!researchesDbIsReadable()) {
        throw new ResearchesDbIsNotReadableException();
    }

    $researches = getAllResearches();
    $new_data = [];
    $deleted = null;
    
    foreach ($researches as $research) {
        if ($research['creator_id'] == $creator_id &&
            $research['id'] == $research_id)
        {
            $deleted = $research;
            continue;
        }
        $new_data[] = $research;
    }
    
    if (!$deleted) {
        throw new ResearchNotFoundException();
    }

    deleteResearchDirectory($creator_id, $research_id);
    fillResearchesDb($new_data);

    return $deleted;
}


function getResearchFilesWithContent($user_id, $research_id)
{
    function scanDirectoryWithContent($dir, $relative_path, &$files)
    {
        $items = scandir($dir);
        
        foreach ($items as $item) {
            if ($item == '.' || $item == '..' || $item == '.myvcs') {
                continue;
            }
            
            $full_path = $dir . '/' . $item;
            $relative = $relative_path ? $relative_path . '/' . $item : $item;
            
            if (is_dir($full_path)) {
                scanDirectoryWithContent($full_path, $relative, $files);
            } else {
                $content = file_get_contents($full_path);
                $base64_content = base64_encode($content);
                
                $files[] = [
                    'name' => $relative,
                    'data' => $base64_content
                ];
            }
        }
    }


    if (!researchesDbIsReadable()) {
        throw new ResearchesDbIsNotReadableException();
    }
    
    $research = getResearchById($user_id, $research_id);
    if (!$research) {
        throw new ResearchNotFoundException();
    }

    $username = getUsernameFromId($user_id);
    $research_path = 'researches/' . $username . '/' . $research['name'];
    
    $files = [];
    scanDirectoryWithContent($research_path, '', $files);
    
    return $files;
}


function getUsernameFromId($user_id)
{
    $users = getUsers();
    foreach ($users as $user) {
        if ($user['id'] == $user_id) {
            return $user['username'];
        }
    }
    return null;
}


function getResearchNameFromId($id)
{
    $researches = getAllResearches();
    foreach ($researches as $r)
    {
        if ($r["id"] == $id)
        {
            return $r["name"];
        }
    }
    return null;
}


function deleteResearchFile($user_id, $research_id, $filename)
{
    $username = getUsernameFromId($user_id);
    if (!$username)
    {
        throw new UserNotFoundException();
    }

    $researchName = getResearchNameFromId($research_id);
    if (!$researchName)
    {
        throw new ResearchNotFoundException();
    }

    $pathToFile = sprintf(
        "%s/%s/%s",
        RESEARCHES_PATH,
        $username,
        $researchName
    );

    return unlink($pathToFile);
}

function moveFileToResearch($user_id, $research_id, $filename, $tmp_path)
{
    $user = getUserById($user_id);
    if (!$user) {
        throw new UserNotFoundException();
    }
    
    $research = getResearchById($user_id, $research_id);
    if (!$research) {
        throw new ResearchNotFoundException();
    }
    
    $username = $user['username'];
    $research_name = $research['name'];
    $research_dir = __DIR__ . '/researches/' . $username . '/' . $research_name;
    
    if (!file_exists($research_dir)) {
        if (!mkdir($research_dir, 0777, true)) {
            throw new FileMoveException();
        }
    }
    
    $target_path = $research_dir . '/' . $filename;
    if (!move_uploaded_file($tmp_path, $target_path)) {
        throw new FileMoveException();
    }
    
    return [
        'name' => $filename,
        'path' => $target_path
    ];
}


// Добавить один коммит (для ручного добавления)
function addResearchCommit($research_id, $commit) {
    if (!file_exists(RESEARCHES_PATH)) {
        return false;
    }
    
    $json = file_get_contents(RESEARCHES_PATH);
    $data = json_decode($json, true);
    
    $found = false;
    foreach ($data as &$research) {
        if ($research['id'] == $research_id) {
            if (!isset($research['versions'])) {
                $research['versions'] = [];
            }
            $research['versions'][] = $commit;
            $found = true;
            break;
        }
    }
    
    if (!$found) {
        return false;
    }
    
    file_put_contents(RESEARCHES_PATH, json_encode($data, JSON_PRETTY_PRINT));
    return true;
}

// Получить коммиты исследования
function getResearchCommits($research_id) {
    if (!file_exists(RESEARCHES_PATH)) {
        error_log("getResearchCommits: File not found: " . RESEARCHES_PATH);
        return [];
    }
    
    $json = file_get_contents(RESEARCHES_PATH);
    if ($json === false) {
        error_log("getResearchCommits: Failed to read file");
        return [];
    }
    
    $data = json_decode($json, true);
    if ($data === null) {
        error_log("getResearchCommits: JSON decode error: " . json_last_error_msg());
        return [];
    }
    
    foreach ($data as $research) {
        if ($research['id'] == $research_id) {
            return $research['versions'] ?? [];
        }
    }
    
    return [];
}

// Сохранить коммиты исследования
function saveResearchCommits($research_id, $commits) {
    if (!file_exists(RESEARCHES_PATH)) {
        return false;
    }
    
    $json = file_get_contents(RESEARCHES_PATH);
    $data = json_decode($json, true);
    
    $found = false;
    foreach ($data as &$research) {
        if ($research['id'] == $research_id) {
            $research['versions'] = $commits;
            $found = true;
            break;
        }
    }
    
    if (!$found) {
        return false;
    }
    
    file_put_contents(RESEARCHES_PATH, json_encode($data, JSON_PRETTY_PRINT));
    return true;
}