package main

import (
	"app/bootstrap"
	"app/services"
	"context"
	laravel "go.laravel.com"
	"log"
)

func main() {
	app, err := laravel.New(bootstrap.Options())
	if err != nil {
		log.Fatal(err)
	}
	defer app.Close()
	defer services.From(app.Context(context.Background())).Close()
	if err := app.Run(context.Background()); err != nil {
		log.Print(err)
	}
}
