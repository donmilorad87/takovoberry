<?php

declare(strict_types=1);

namespace Blueberry\Tests\Support;

use ArrayIterator;
use IteratorAggregate;

class FakeQuery
{
    private array $items;
    private string $modelClass;
    private ?array $order = null;

    public function __construct(array $items, string $modelClass)
    {
        $this->items = $items;
        $this->modelClass = $modelClass;
    }

    public function where(string $field, $value): self
    {
        $this->items = array_values(array_filter($this->items, function ($item) use ($field, $value) {
            if (is_object($item)) {
                $data = method_exists($item, 'toArray') ? $item->toArray() : get_object_vars($item);
            } else {
                $data = (array) $item;
            }
            return isset($data[$field]) && $data[$field] == $value;
        }));

        return $this;
    }

    public function orderBy(string $field, string $direction = 'asc'): self
    {
        $this->order = [$field, strtolower($direction) === 'desc' ? 'desc' : 'asc'];
        return $this;
    }

    public function get(): FakeCollection
    {
        $items = $this->items;

        if ($this->order) {
            [$field, $direction] = $this->order;
            usort($items, function ($a, $b) use ($field, $direction): int {
                $left = is_object($a) ? ($a->{$field} ?? null) : ($a[$field] ?? null);
                $right = is_object($b) ? ($b->{$field} ?? null) : ($b[$field] ?? null);
                if ($left === $right) {
                    return 0;
                }
                $result = ($left < $right) ? -1 : 1;
                return $direction === 'desc' ? -$result : $result;
            });
        }

        $objects = array_map(function ($item) {
            if (is_object($item)) {
                return $item;
            }
            $model = new $this->modelClass();
            $model->fill((array) $item);
            return $model;
        }, $items);

        return new FakeCollection($objects);
    }

    public function first()
    {
        return $this->get()->first();
    }
}

class FakeCollection implements IteratorAggregate
{
    /** @var array<int, object> */
    private array $items;

    public function __construct(array $items)
    {
        $this->items = $items;
    }

    public function getIterator(): ArrayIterator
    {
        return new ArrayIterator($this->items);
    }

    public function toArray(): array
    {
        return array_map(function ($item) {
            if (is_object($item) && method_exists($item, 'toArray')) {
                return $item->toArray();
            }
            return get_object_vars($item);
        }, $this->items);
    }

    public function first()
    {
        return $this->items[0] ?? null;
    }
}

abstract class FakeModel
{
    public static array $data = [];
    protected array $attributes = [];

    public static function query(): FakeQuery
    {
        return new FakeQuery(static::$data, static::class);
    }

    public function fill(array $data): void
    {
        foreach ($data as $key => $value) {
            $this->__set($key, $value);
        }
    }

    public function save(): void
    {
        $record = $this->toArray();
        if (!isset($record['id'])) {
            $record['id'] = $this->nextId();
            $this->attributes['id'] = $record['id'];
            static::$data[] = $record;
            return;
        }

        $updated = false;
        foreach (static::$data as $index => $existing) {
            if (($existing['id'] ?? null) === $record['id']) {
                static::$data[$index] = $record;
                $updated = true;
                break;
            }
        }

        if (!$updated) {
            static::$data[] = $record;
        }
    }

    public function delete(): void
    {
        $id = $this->attributes['id'] ?? null;
        if ($id === null) {
            return;
        }
        static::$data = array_values(array_filter(static::$data, function ($item) use ($id) {
            return ($item['id'] ?? null) !== $id;
        }));
    }

    public function toArray(): array
    {
        return $this->attributes;
    }

    public function __get(string $name)
    {
        return $this->attributes[$name] ?? null;
    }

    public function __set(string $name, $value): void
    {
        $this->attributes[$name] = $value;
    }

    public function __isset(string $name): bool
    {
        return array_key_exists($name, $this->attributes);
    }

    public function __unset(string $name): void
    {
        unset($this->attributes[$name]);
    }

    private function nextId(): int
    {
        $max = 0;
        foreach (static::$data as $item) {
            $max = max($max, (int) ($item['id'] ?? 0));
        }
        return $max + 1;
    }
}

class FakePlantation extends FakeModel { public static array $data = []; }
class FakeVisit extends FakeModel { public static array $data = []; }
class FakeWaterAnalysis extends FakeModel { public static array $data = []; }
class FakeSoilAnalysis extends FakeModel { public static array $data = []; }
class FakeSapAnalysis extends FakeModel { public static array $data = []; }
