<?php

namespace App\Support;

class Broadcast
{
    public static function safe(mixed $event): void
    {
        try {
            broadcast($event);
        } catch (\Throwable $e) {
            report($e);
        }
    }
}
