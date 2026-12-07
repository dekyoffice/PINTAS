<?php

namespace App\Events;

use App\Models\Ticket;
use App\Models\WaLog;
use App\Support\ApiPresenter;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcastNow;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class MessageCreated implements ShouldBroadcastNow
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(
        public Ticket $ticket,
        public WaLog $log,
    ) {}

    public function broadcastOn(): array
    {
        $channels = [new PrivateChannel('ticket.'.$this->ticket->id)];

        if ($this->ticket->user_id) {
            $channels[] = new PrivateChannel('users.'.$this->ticket->user_id);
        }

        return $channels;
    }

    public function broadcastWith(): array
    {
        $this->ticket->loadMissing('user');

        return [
            'ticket_id' => $this->ticket->id,
            'nomor_tiket' => ApiPresenter::nomorTiket($this->ticket->id),
            'message' => ApiPresenter::message($this->log, $this->ticket),
        ];
    }
}
