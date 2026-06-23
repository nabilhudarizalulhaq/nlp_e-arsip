<?php

namespace App\Http\Middleware;

use App\Support\Role;
use Closure;
use Illuminate\Http\Request;

class RoleMiddleware
{
    public function handle(Request $request, Closure $next, ...$roles)
    {
        $user = $request->user();
        abort_unless($user, 401);
        
        $userRole = $user->role;

        abort_unless(in_array($userRole, $roles, true), 403);

        return $next($request);
    }
}
