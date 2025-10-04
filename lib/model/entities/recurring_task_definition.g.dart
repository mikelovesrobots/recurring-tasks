// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring_task_definition.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RecurringTaskDefinitionAdapter
    extends TypeAdapter<RecurringTaskDefinition> {
  @override
  final int typeId = 9;

  @override
  RecurringTaskDefinition read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RecurringTaskDefinition(
      id: fields[0] as String,
      title: fields[1] as String,
      energyReward: (fields[2] as num).toInt(),
      category: fields[3] as TaskCategory,
      rrule: fields[4] as String,
      startDate: fields[5] as DateTime,
      endDate: fields[6] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, RecurringTaskDefinition obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.energyReward)
      ..writeByte(3)
      ..write(obj.category)
      ..writeByte(4)
      ..write(obj.rrule)
      ..writeByte(5)
      ..write(obj.startDate)
      ..writeByte(6)
      ..write(obj.endDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringTaskDefinitionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
