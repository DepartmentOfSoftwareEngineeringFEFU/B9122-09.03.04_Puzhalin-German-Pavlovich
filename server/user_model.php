<?php


class DuplicateUserFoundException extends Exception {}
class UserNotFoundException extends Exception {}
class UserStillHasResearchesException extends Exception {}

class UsersDbIsNotWritableException extends Exception {}
class UsersDbIsNotReadableException extends Exception {}


function usersDbIsWritable()
{
    return is_writable('users.csv');
}


function usersDbIsReadable()
{
    return is_readable('users.csv');
}


function getNextUserId()
{
    $users = getUsersInternal();

    $next_id = 1;
    foreach ($users as $user) {
        if ($user['id'] >= $next_id) {
            $next_id = $user['id'] + 1;
        }
    }

    return $next_id;
}



function getUsers()
{
    $users = getUsersInternal();

    if (!$users) {
        throw new UsersDbIsNotReadableException();
    }

    return $users;
}


# !!!!!! Подумать над тем, как обрабатывать ошибки в true\false функциях !!!!!!!
function userExist($id)
{
    $result = getUserByIdInternal($id);
    return !is_null($result);
}


function getUserById($id)
{
    $users = getUsersInternal();

    if (!$users) {
        throw new UsersDbIsNotReadableException();
    }

    foreach ($users as $user) {
        if ($user['id'] == $id) {
            return $user;
        }
    }
    return null;
}

function getUsernameById($id)
{
    $users = getUsersInternal();

    if (!$users) {
        return null;
    }

    foreach ($users as $user) {
        if ($user['id'] == $id) {
            return $user['username'];
        }
    }

    return null;
}

function getUserByIdInternal($id)
{
    $users = getUsersInternal();

    if (!$users) {
        return null;
    }

    foreach ($users as $user) {
        if ($user['id'] == $id) {
            return $user;
        }
    }

    return null;
}


function usersEqual($user1, $user2)
{
    return $user1['username'] == $user2['username'];
}


function userUnique($user_for_check)
{
    $users = getUsersInternal();

    foreach ($users as $user) {
        if (usersEqual($user_for_check, $user)) {
            return false;
        }
    }

    return true;
}

function getUsersInternal()
{
    if (!file_exists('users.csv')) {
        return [];
    }
    
    if (!usersDbIsReadable()) {
        return [];
    }

    $lines = file(
        'users.csv',
        FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES
    );

    if (!$lines || empty($lines)) {
        return [];
    }

    $users = [];
    
    foreach ($lines as $line) {
        $parts = str_getcsv($line);
        
        // Пропускаем заголовок
        if ($parts[0] == 'id' || empty($parts[0]) || !is_numeric($parts[0])) {
            continue;
        }
        
        if (count($parts) < 5) {
            continue;
        }
        
        $users[] = [
            'id' => $parts[0],
            'username' => $parts[1],
            'name' => $parts[2],
            'email' => $parts[3] ?? '',
            'password' => $parts[4] ?? ''
        ];
    }
    
    return $users;
}

function createUser($new_user)
{
    if (!userUnique($new_user)) {
        throw new DuplicateUserFoundException();
    }

    if (!usersDbIsReadable()) {
        throw new UsersDbIsNotWritableException();
    }

    $next_id = getNextUserId();

    $line = sprintf(
        "%s,%s,%s,%s,%s\n",
        $next_id,
        $new_user['username'],
        $new_user['name'],
        $new_user['email'],
        $new_user['password']
    );

    file_put_contents('users.csv', $line, FILE_APPEND);
    
    return $new_user;
}


function deleteUserById($id)
{
    if (!usersDbIsReadable()) {
        throw new UsersDbIsNotReadableException();
    }
    if (!usersDbIsWritable()) {
        throw new UsersDbIsNotWritableException();
    }

    $users = getUsersInternal();

    $found = null;
    $new_users = [];
    
    foreach ($users as $user) {
        if ($user['id'] == $id) {
            $found = $user;
            continue;
        }
        $new_users[] = $user;
    }
    
    if (!$found) {
        throw new UserNotFoundException();
    }

    $userResearches = getUserResearchesInternal($id);

    if (!empty($userResearches)) {
        throw new UserStillHasResearchesException();
    }

    $fp = fopen('users.csv', 'w');
    
    foreach ($new_users as $user) {
        $line = sprintf(
            "%s,%s,%s,%s\n",
            $user['id'],
            $user['username'],
            $user['name'],
            $user['password']
        );
        fwrite($fp, $line);
    }
    
    fclose($fp);
    
    return $found;
}