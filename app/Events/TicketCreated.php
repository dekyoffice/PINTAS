<?php

namespace App\Events;

use App\Models\Ticket;
use App\Support\ApiPresenter;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcastNow;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class TicketCreated implements ShouldBroadcastNow
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(
        public Ticket $ticket,
    ) {}

    public function broadcastOn(): array
    {
        return [new PrivateChannel('helpdesk')];
    }

    public function broadcastWith(): array
    {
        return [
            'ticket' => ApiPresenter::ticket($this->ticket),
        ];
    }
}
