package com.example.ui.screens

import android.app.TimePickerDialog
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AccessTime
import androidx.compose.material.icons.filled.AddCircle
import androidx.compose.material.icons.filled.Alarm
import androidx.compose.material.icons.filled.DeleteOutline
import androidx.compose.material.icons.filled.Description
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.ui.theme.DostBlue
import com.example.ui.theme.DostCard
import com.example.ui.theme.DostGold
import com.example.ui.theme.DostListeningAccent
import com.example.ui.theme.DostTextMuted
import com.example.ui.theme.DostTextPrimary
import java.util.Calendar
import java.util.Locale

@Composable
fun NotesTab(
    notes: List<String>,
    reminders: List<String>,
    onAddNote: (String) -> Unit,
    onDeleteNote: (Int) -> Unit,
    onAddReminder: (String) -> Unit,
    onDeleteReminder: (Int) -> Unit
) {
    var addingReminder by remember { mutableStateOf<Boolean?>(null) }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 16.dp, bottom = 104.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        item {
            Text(
                text = "نوٹس اور یاد دہانیاں",
                style = MaterialTheme.typography.headlineMedium,
                color = DostTextPrimary
            )
            Spacer(modifier = Modifier.height(6.dp))
        }

        item {
            SectionHeader(
                title = "⏰ یاد دہانیاں",
                count = reminders.size,
                onAdd = { addingReminder = true },
                testTag = "add_reminder_button"
            )
        }
        if (reminders.isEmpty()) {
            item {
                EmptyHint("ابھی کچھ محفوظ نہیں۔ آواز سے کہیں: یاد دہانی لگاؤ…")
            }
        } else {
            itemsIndexed(reminders, key = { idx, item -> "r_${idx}_$item" }) { index, item ->
                NoteRowCard(
                    text = item,
                    isReminder = true,
                    onDelete = { onDeleteReminder(index) }
                )
            }
        }

        item { Spacer(modifier = Modifier.height(10.dp)) }

        item {
            SectionHeader(
                title = "📝 نوٹس",
                count = notes.size,
                onAdd = { addingReminder = false },
                testTag = "add_note_button"
            )
        }
        if (notes.isEmpty()) {
            item {
                EmptyHint("ابھی کچھ محفوظ نہیں۔ آواز سے کہیں: نوٹ لکھو…")
            }
        } else {
            itemsIndexed(notes, key = { idx, item -> "n_${idx}_$item" }) { index, item ->
                NoteRowCard(
                    text = item,
                    isReminder = false,
                    onDelete = { onDeleteNote(index) }
                )
            }
        }
    }

    addingReminder?.let { isReminder ->
        AddItemDialog(
            isReminder = isReminder,
            onDismiss = { addingReminder = null },
            onSave = { value ->
                addingReminder = null
                if (isReminder) onAddReminder(value) else onAddNote(value)
            }
        )
    }
}

@Composable
private fun SectionHeader(title: String, count: Int, onAdd: () -> Unit, testTag: String) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = title,
            fontSize = 19.sp,
            fontWeight = FontWeight.Bold,
            color = DostGold
        )
        Spacer(modifier = Modifier.width(8.dp))
        Text(
            text = "$count",
            fontSize = 12.sp,
            fontWeight = FontWeight.Bold,
            color = Color.Black,
            modifier = Modifier
                .background(DostGold, RoundedCornerShape(99.dp))
                .padding(horizontal = 8.dp, vertical = 2.dp)
        )
        Spacer(modifier = Modifier.weight(1f))
        IconButton(
            onClick = onAdd,
            modifier = Modifier.testTag(testTag)
        ) {
            Icon(
                imageVector = Icons.Filled.AddCircle,
                contentDescription = stringResource(R.string.cd_add_item),
                tint = DostBlue,
                modifier = Modifier.size(30.dp)
            )
        }
    }
}

@Composable
private fun EmptyHint(text: String) {
    Text(
        text = text,
        color = DostTextMuted,
        fontSize = 15.sp,
        lineHeight = 24.sp,
        modifier = Modifier
            .fillMaxWidth()
            .background(DostCard.copy(alpha = 0.5f), RoundedCornerShape(14.dp))
            .padding(14.dp)
    )
}

@Composable
private fun NoteRowCard(
    text: String,
    isReminder: Boolean,
    onDelete: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = DostCard)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(start = 14.dp, top = 8.dp, bottom = 8.dp, end = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(
                imageVector = if (isReminder) Icons.Filled.Alarm else Icons.Filled.Description,
                contentDescription = null,
                tint = DostGold,
                modifier = Modifier.size(22.dp)
            )
            Spacer(modifier = Modifier.width(12.dp))
            Text(
                text = text,
                fontSize = 16.sp,
                lineHeight = 24.sp,
                color = DostTextPrimary,
                modifier = Modifier.weight(1f)
            )
            IconButton(onClick = onDelete) {
                Icon(
                    imageVector = Icons.Filled.DeleteOutline,
                    contentDescription = stringResource(R.string.cd_delete_item),
                    tint = DostListeningAccent
                )
            }
        }
    }
}

@Composable
private fun AddItemDialog(
    isReminder: Boolean,
    onDismiss: () -> Unit,
    onSave: (String) -> Unit
) {
    val context = LocalContext.current
    var text by remember { mutableStateOf("") }
    var pickedTime by remember { mutableStateOf<String?>(null) }

    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = DostCard,
        title = { Text(if (isReminder) "نئی یاد دہانی" else "نیا نوٹ", color = DostTextPrimary) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(
                    value = text,
                    onValueChange = { text = it },
                    placeholder = { Text("یہاں لکھیں…") },
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("note_dialog_input")
                )
                if (isReminder) {
                    TextButton(
                        onClick = {
                            val cal = Calendar.getInstance()
                            TimePickerDialog(
                                context,
                                { _, hourOfDay, minute ->
                                    val amPm = if (hourOfDay < 12) "AM" else "PM"
                                    val h12 = if (hourOfDay % 12 == 0) 12 else hourOfDay % 12
                                    pickedTime = String.format(Locale.US, "%d:%02d %s", h12, minute, amPm)
                                },
                                cal.get(Calendar.HOUR_OF_DAY),
                                cal.get(Calendar.MINUTE),
                                false
                            ).show()
                        }
                    ) {
                        Icon(Icons.Filled.AccessTime, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(pickedTime?.let { "وقت: $it" } ?: "وقت چنیں (اختیاری)")
                    }
                }
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("نہیں") }
        },
        confirmButton = {
            Button(
                onClick = {
                    val clean = text.trim()
                    if (clean.isNotEmpty()) {
                        val suffix = pickedTime?.let { " — $it" }.orEmpty()
                        onSave("$clean$suffix")
                    }
                },
                colors = ButtonDefaults.buttonColors(containerColor = DostBlue),
                modifier = Modifier.testTag("note_dialog_save_button")
            ) {
                Text("محفوظ کریں", color = Color.White)
            }
        }
    )
}
