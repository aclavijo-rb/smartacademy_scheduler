// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"


class Queue {    
    constructor() {
        this.elements = []
    }

    enqueue(element) {
        this.elements.push(element)
    }

    dequeue() {
        this.elements.shift()
    }

    size() {
        this.elements.size
    }

    peek() {
        this.elements[0]
    }

    isEmpty(){
        this.elements == []
    }
}