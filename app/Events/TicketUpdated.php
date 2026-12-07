<?php

namespace App\Events;

use App\Models\Ticket;
use App\Support\ApiPresenter;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcastNow;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class TicketUpdated implements ShouldBroadcastNow
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(
        public Ticket $ticket,
        public string $action,
    ) {}

    public function broadcastOn(): array
    {
        $channels = [
            new PrivateChannel('ticket.'.$this->ticket->id),
            new PrivateChannel('helpdesk'),
        ];

        if ($this->ticket->user_id) {
            $channels[] = new PrivateChannel('users.'.$this->ticket->user_id);
        }

        return $channels;
    }

    public function broadcastWith(): array
    {
        return [
            'action' => $this->action,
            'nomor_tiket' => ApiPresenter::nomorTiket($this->ticket->id),
            'ticket' => ApiPresenter::ticket($this->ticket),
        ];
    }
}
