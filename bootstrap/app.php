<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
<<<<<<< HEAD
use Illuminate\Support\Facades\Broadcast;
=======
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
<<<<<<< HEAD
        then: function () {
            Broadcast::routes(['middleware' => ['auth:api']]);
            require base_path('routes/channels.php');
        },
=======
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'role' => \App\Http\Middleware\EnsureUserHasRole::class,
        ]);

        $middleware->redirectUsersTo(function (Request $request): string {
            return match ($request->user()?->role) {
                'admin' => route('admin.dashboard'),
                'front_desk' => route('frontdesk.dashboard'),
                default => route('staf.dashboard'),
            };
        });

        $middleware->validateCsrfTokens(except: [
            'api/*',
            'webhook/*',
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
