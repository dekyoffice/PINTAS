<?php

use App\Models\Ticket;
use Illuminate\Support\Facades\Broadcast;

Broadcast::channel('ticket.{ticketId}', function ($user, $ticketId) {
    $ticket = Ticket::with('user')->find($ticketId);

    if (! $ticket) {
        return false;
    }

    if ($user->role === 'admin') {
        return true;
    }

    if ((int) $ticket->user_id === (int) $user->id) {
        return true;
    }

    return $ticket->user !== null
        && $user->bidang_id !== null
        && (int) $ticket->user->bidang_id === (int) $user->bidang_id;
});

Broadcast::channel('users.{userId}', function ($user, $userId) {
    return (int) $user->id === (int) $userId;
});

Broadcast::channel('helpdesk', function ($user) {
    return $user !== null;
});
