package com.slick.carclip

import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.core.view.isVisible
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import coil.load
import com.slick.carclip.databinding.ItemClipBinding

class ClipAdapter(
    private val onOpen: (Clip) -> Unit,
    private val onRemove: ((Clip) -> Unit)? = null,
) : ListAdapter<Clip, ClipAdapter.Holder>(Diff) {

    class Holder(val binding: ItemClipBinding) : RecyclerView.ViewHolder(binding.root)

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int) =
        Holder(ItemClipBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val clip = getItem(position)
        with(holder.binding) {
            title.text = clip.title ?: root.context.getString(R.string.clip_untitled)
            author.text = clip.author
            author.isVisible = clip.author != null
            thumbnail.load(clip.thumbnail)
            root.setOnClickListener { onOpen(clip) }
            remove.isVisible = onRemove != null
            remove.setOnClickListener { onRemove?.invoke(clip) }
        }
    }

    private object Diff : DiffUtil.ItemCallback<Clip>() {
        override fun areItemsTheSame(oldItem: Clip, newItem: Clip) = oldItem.id == newItem.id
        override fun areContentsTheSame(oldItem: Clip, newItem: Clip) = oldItem == newItem
    }
}
