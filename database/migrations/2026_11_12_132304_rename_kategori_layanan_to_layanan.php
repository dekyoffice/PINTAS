<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('tickets', function (Blueprint $table) {
            $table->dropForeign(['id_kategori_api']);
        });

        Schema::rename('kategori_layanan', 'layanan');

        Schema::table('tickets', function (Blueprint $table) {
            $table->renameColumn('id_kategori_api', 'id_layanan');
        });

        Schema::table('tickets', function (Blueprint $table) {
            $table->foreign('id_layanan')->references('id')->on('layanan')->onDelete('set null');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('tickets', function (Blueprint $table) {
            $table->dropForeign(['id_layanan']);
        });

        Schema::rename('layanan', 'kategori_layanan');

        Schema::table('tickets', function (Blueprint $table) {
            $table->renameColumn('id_layanan', 'id_kategori_api');
        });

        Schema::table('tickets', function (Blueprint $table) {
            $table->foreign('id_kategori_api')->references('id')->on('kategori_layanan')->onDelete('set null');
        });
    }
};
