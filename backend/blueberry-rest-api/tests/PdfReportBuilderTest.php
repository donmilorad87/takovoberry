<?php

declare(strict_types=1);

namespace Blueberry\Tests;

use Blueberry\Support\PdfReportBuilder;
use PHPUnit\Framework\TestCase;

final class PdfReportBuilderTest extends TestCase
{
    private string $root;

    protected function setUp(): void
    {
        parent::setUp();
        $this->root = sys_get_temp_dir() . '/blueberry-pdf-test-' . uniqid();
        mkdir($this->root . '/uploads/2026', 0777, true);
        file_put_contents($this->root . '/secret.php', '<?php // secret');
        file_put_contents($this->root . '/uploads/2026/photo.jpg', 'jpg');
        $GLOBALS['upload_dir'] = ['baseurl' => 'https://example.test/uploads', 'basedir' => $this->root . '/uploads'];
        $GLOBALS['wp_environment_type'] = 'production';
    }

    protected function tearDown(): void
    {
        unlink($this->root . '/uploads/2026/photo.jpg');
        unlink($this->root . '/secret.php');
        rmdir($this->root . '/uploads/2026');
        rmdir($this->root . '/uploads');
        rmdir($this->root);
        parent::tearDown();
    }

    public function test_upload_url_maps_to_the_file_inside_uploads(): void
    {
        $path = $this->call('localPathFromUrl', 'https://example.test/uploads/2026/photo.jpg');

        $this->assertSame(realpath($this->root . '/uploads/2026/photo.jpg'), $path);
    }

    public function test_upload_url_cannot_climb_out_of_uploads(): void
    {
        $this->assertSame('', $this->call('localPathFromUrl', 'https://example.test/uploads/../secret.php'));
        $this->assertSame('', $this->call('localPathFromUrl', 'https://example.test/uploads/2026/%2e%2e/../secret.php'));
    }

    public function test_loopback_and_private_urls_are_refused_in_production(): void
    {
        $this->assertSame('', $this->call('sanitizeRemoteUrl', 'http://127.0.0.1:6379/'));
        $this->assertSame('', $this->call('sanitizeRemoteUrl', 'http://localhost/wp-admin/'));
        $this->assertSame('https://cdn.example.org/a.jpg', $this->call('sanitizeRemoteUrl', 'https://cdn.example.org/a.jpg'));
    }

    public function test_loopback_urls_are_allowed_in_local_development(): void
    {
        $GLOBALS['wp_environment_type'] = 'local';

        $this->assertSame('https://localhost:9443/a.jpg', $this->call('sanitizeRemoteUrl', 'https://localhost:9443/a.jpg'));
    }

    private function call(string $method, string $argument): string
    {
        return (new \ReflectionMethod(PdfReportBuilder::class, $method))->invoke(null, $argument);
    }
}
